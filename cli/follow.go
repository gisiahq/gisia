package main

import (
	"bufio"
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"os"
	"strconv"
	"strings"
	"time"
)

const (
	channelName    = "Cli::NotesChannel"
	idleTimeout    = 30 * time.Second
	maxBackoff     = 30 * time.Second
	initialBackoff = time.Second
)

type fatalError struct{ error }

type cableMessage struct {
	Type      string          `json:"type"`
	Message   json.RawMessage `json:"message"`
	Reason    string          `json:"reason"`
	Reconnect *bool           `json:"reconnect"`
}

type follower struct {
	target     *target
	token      string
	once       bool
	identifier string
	out        *bufio.Writer
	subscribed bool
}

func runFollow(args []string) error {
	once := false
	var positional []string
	for _, arg := range args {
		switch arg {
		case "--once", "-once":
			once = true
		default:
			if strings.HasPrefix(arg, "-") {
				return fmt.Errorf("unknown flag %s", arg)
			}
			positional = append(positional, arg)
		}
	}

	t, err := resolveTarget(positional)
	if err != nil {
		return err
	}
	if t.Type == "" {
		return fmt.Errorf("follow needs an issue, merge request or epic URL, like %s/group/project/-/issues/43", t.Base)
	}

	token, err := tokenFor(t)
	if err != nil {
		return err
	}

	identifier, err := json.Marshal(map[string]any{
		"channel":       channelName,
		"namespace_id":  t.Namespace,
		"noteable_type": t.Type,
		"noteable_iid":  t.IID,
	})
	if err != nil {
		return err
	}

	f := &follower{
		target:     t,
		token:      token,
		once:       once,
		identifier: string(identifier),
		out:        bufio.NewWriter(os.Stdout),
	}

	backoff := initialBackoff
	for {
		done, err := f.connect()
		if done {
			return nil
		}

		var fatal fatalError
		if errors.As(err, &fatal) {
			return fatal.error
		}

		if f.subscribed {
			backoff = initialBackoff
		}
		f.subscribed = false

		fmt.Fprintf(os.Stderr, "gisia-cli: connection lost (%v), reconnecting in %s; comments posted meanwhile are missed\n", err, backoff)
		time.Sleep(backoff)
		backoff = min(backoff*2, maxBackoff)
	}
}

func (f *follower) cableURL() string {
	return "ws" + strings.TrimPrefix(f.target.Base, "http") + "/-/cable"
}

func (f *follower) connect() (bool, error) {
	header := http.Header{}
	header.Set("PRIVATE-TOKEN", f.token)
	header.Set("Origin", f.target.Base)
	header.Set("User-Agent", userAgent())

	ws, err := dialWebSocket(f.cableURL(), header)
	if err != nil {
		return false, err
	}
	defer ws.close()

	for {
		ws.setReadTimeout(idleTimeout)
		data, err := ws.readMessage()
		if err != nil {
			return false, err
		}

		var msg cableMessage
		if err := json.Unmarshal(data, &msg); err != nil {
			continue
		}

		switch msg.Type {
		case "welcome":
			subscribe, _ := json.Marshal(map[string]string{"command": "subscribe", "identifier": f.identifier})
			if err := ws.writeText(subscribe); err != nil {
				return false, err
			}
			continue
		case "ping":
			continue
		case "confirm_subscription":
			f.subscribed = true
			fmt.Fprintf(os.Stderr, "gisia-cli: following %s\n", f.target.itemURL())
			continue
		case "reject_subscription":
			return false, fatalError{fmt.Errorf("cannot follow %s: it does not exist or you cannot read it", f.target.itemURL())}
		case "disconnect":
			if msg.Reason == "unauthorized" || (msg.Reconnect != nil && !*msg.Reconnect) {
				return false, fatalError{fmt.Errorf("server closed the connection: %s (check the token)", msg.Reason)}
			}
			return false, fmt.Errorf("server asked to reconnect: %s", msg.Reason)
		}

		if len(msg.Message) == 0 {
			continue
		}

		if err := f.print(msg.Message); err != nil {
			return false, fatalError{err}
		}
		if f.once {
			return true, nil
		}
	}
}

func (f *follower) print(event json.RawMessage) error {
	var note struct {
		ID int64 `json:"id"`
	}
	if err := json.Unmarshal(event, &note); err != nil {
		return nil
	}

	line := bytes.TrimSpace(event)
	if note.ID > 0 && len(line) > 2 && line[len(line)-1] == '}' {
		webURL, _ := json.Marshal(f.target.itemURL() + "#note_" + strconv.FormatInt(note.ID, 10))
		line = append(append(append(append([]byte{}, line[:len(line)-1]...), `,"web_url":`...), webURL...), '}')
	}

	if _, err := f.out.Write(append(line, '\n')); err != nil {
		return err
	}

	return f.out.Flush()
}
