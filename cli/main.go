package main

import (
	"fmt"
	"os"
)

var version = "dev"

const maxErrorBytes = 2000

const usage = `gisia-cli: follow comments on a Gisia issue, merge request or epic.

Usage:
  gisia-cli help [url]            print the full briefing from the server
  gisia-cli info [url]            print your user on the URL's host (JSON)
  gisia-cli follow [url] [--once] print each new comment as one JSON line
  gisia-cli api <method> <path|url> [--data <json>|@file|-] [--url <url>]
                                  call the API with your token
  gisia-cli version

<url> defaults to GISIA_URL. The token comes from GISIA_BOT_TOKEN (sent only
to GISIA_URL's host) or from ~/.config/gisia/config.toml:

  ["gisia.example.com"]
  token = "<personal access token>"
`

func main() {
	if err := run(os.Args[1:]); err != nil {
		fmt.Fprintln(os.Stderr, "gisia-cli:", err)
		os.Exit(1)
	}
}

func run(args []string) error {
	if len(args) == 0 {
		fmt.Print(usage)
		return nil
	}

	command, rest := args[0], args[1:]
	switch command {
	case "help", "-h", "--help":
		return runHelp(rest)
	case "info":
		return runGet(rest, "/api/v4/user", "application/json")
	case "follow":
		return runFollow(rest)
	case "api":
		return runAPI(rest)
	case "version", "--version":
		fmt.Println(version)
		return nil
	default:
		fmt.Fprint(os.Stderr, usage)
		return fmt.Errorf("unknown command %q", command)
	}
}

func runHelp(args []string) error {
	t, err := resolveTarget(args)
	if err != nil {
		fmt.Print(usage)
		return nil
	}

	token, err := tokenFor(t)
	if err != nil {
		return err
	}

	body, err := apiGet(t, token, "/api/v4/cli/ping", "text/markdown")
	if err != nil {
		return err
	}

	_, err = os.Stdout.Write(body)
	return err
}

func runGet(args []string, path, accept string) error {
	t, err := resolveTarget(args)
	if err != nil {
		return err
	}

	token, err := tokenFor(t)
	if err != nil {
		return err
	}

	body, err := apiGet(t, token, path, accept)
	if len(body) > 0 {
		if err != nil {
			os.Stderr.Write(body[:min(len(body), maxErrorBytes)])
			fmt.Fprintln(os.Stderr)
		} else {
			os.Stdout.Write(body)
			fmt.Println()
		}
	}

	return err
}
