package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"strings"
)

const apiUsage = "usage: gisia-cli api <method> <path|url> [--data <json>|@file|-] [--url <url>]"

var apiMethods = map[string]bool{
	http.MethodGet:    true,
	http.MethodPost:   true,
	http.MethodPut:    true,
	http.MethodPatch:  true,
	http.MethodDelete: true,
}

func runAPI(args []string) error {
	var positional []string
	var data, urlFlag string
	hasData := false

	for i := 0; i < len(args); i++ {
		switch args[i] {
		case "--data", "-d":
			if i+1 >= len(args) {
				return errors.New("--data needs a value\n" + apiUsage)
			}
			i++
			data = args[i]
			hasData = true
		case "--url":
			if i+1 >= len(args) {
				return errors.New("--url needs a value\n" + apiUsage)
			}
			i++
			urlFlag = args[i]
		default:
			positional = append(positional, args[i])
		}
	}
	if len(positional) != 2 {
		return errors.New(apiUsage)
	}

	method := strings.ToUpper(positional[0])
	if !apiMethods[method] {
		return fmt.Errorf("unsupported method %q\n%s", positional[0], apiUsage)
	}

	t, path, err := apiTarget(positional[1], urlFlag)
	if err != nil {
		return err
	}

	body, err := readData(data, hasData)
	if err != nil {
		return err
	}

	token, err := tokenFor(t)
	if err != nil {
		return err
	}

	return apiDo(t, token, method, path, body)
}

func apiTarget(ref, urlFlag string) (*target, string, error) {
	if strings.Contains(ref, "://") {
		t, err := parseTarget(ref)
		if err != nil {
			return nil, "", err
		}
		if urlFlag != "" {
			flagTarget, err := parseTarget(urlFlag)
			if err != nil {
				return nil, "", err
			}
			if flagTarget.Base != t.Base {
				return nil, "", fmt.Errorf("%s is not on %s", ref, flagTarget.Base)
			}
		}

		u, err := url.Parse(ref)
		if err != nil {
			return nil, "", err
		}

		return t, u.RequestURI(), nil
	}

	if !strings.HasPrefix(ref, "/") || strings.HasPrefix(ref, "//") {
		return nil, "", fmt.Errorf("path %q must start with a single /", ref)
	}

	var targetArgs []string
	if urlFlag != "" {
		targetArgs = []string{urlFlag}
	}
	t, err := resolveTarget(targetArgs)
	if err != nil {
		return nil, "", err
	}

	return t, ref, nil
}

func readData(data string, hasData bool) ([]byte, error) {
	if !hasData {
		return nil, nil
	}

	var body []byte
	var err error
	switch {
	case data == "-":
		body, err = io.ReadAll(io.LimitReader(os.Stdin, maxBodyBytes))
	case strings.HasPrefix(data, "@"):
		body, err = os.ReadFile(data[1:])
	default:
		body = []byte(data)
	}
	if err != nil {
		return nil, err
	}

	if !json.Valid(body) {
		return nil, errors.New("--data is not valid JSON, nothing was sent")
	}

	return body, nil
}

func apiDo(t *target, token, method, path string, body []byte) error {
	var reader io.Reader
	if body != nil {
		reader = bytes.NewReader(body)
	}

	req, err := http.NewRequest(method, t.Base+path, reader)
	if err != nil {
		return err
	}
	req.Header.Set("PRIVATE-TOKEN", token)
	req.Header.Set("User-Agent", userAgent())
	req.Header.Set("Accept", "*/*")
	if body != nil {
		req.Header.Set("Content-Type", "application/json")
	}

	resp, err := httpClient.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()

	respBody, err := io.ReadAll(io.LimitReader(resp.Body, maxBodyBytes))
	if err != nil {
		return err
	}

	if resp.StatusCode/100 != 2 {
		if len(respBody) > 0 {
			os.Stderr.Write(respBody[:min(len(respBody), maxErrorBytes)])
			fmt.Fprintln(os.Stderr)
		}
		return fmt.Errorf("%s %s returned %s", method, path, resp.Status)
	}

	os.Stdout.Write(respBody)
	if len(respBody) > 0 && respBody[len(respBody)-1] != '\n' {
		fmt.Println()
	}

	return nil
}
