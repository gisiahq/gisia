package main

import (
	"bufio"
	"errors"
	"fmt"
	"net/url"
	"os"
	"path/filepath"
	"strings"
)

func configPath() string {
	home, err := os.UserHomeDir()
	if err != nil {
		return filepath.Join("~", ".config", "gisia", "config.toml")
	}

	return filepath.Join(home, ".config", "gisia", "config.toml")
}

func tokenFor(t *target) (string, error) {
	if token := os.Getenv("GISIA_BOT_TOKEN"); token != "" {
		envURL := os.Getenv("GISIA_URL")
		if envURL == "" {
			return "", errors.New("GISIA_BOT_TOKEN is set but GISIA_URL is not; set GISIA_URL so the token is only sent to that host")
		}

		envTarget, err := parseTarget(envURL)
		if err != nil {
			return "", fmt.Errorf("GISIA_URL: %w", err)
		}
		if envTarget.Base == t.Base {
			return token, nil
		}
	}

	tokens, err := readConfig(configPath())
	if err != nil && !errors.Is(err, os.ErrNotExist) {
		return "", err
	}
	if token := tokens[t.Host]; token != "" {
		return token, nil
	}

	return "", fmt.Errorf("no token for %s: set GISIA_BOT_TOKEN and GISIA_URL=%s, or add to %s:\n\n[%q]\ntoken = \"<personal access token>\"", t.Host, t.Base, configPath(), t.Host)
}

func readConfig(path string) (map[string]string, error) {
	tokens := map[string]string{}

	file, err := os.Open(path)
	if err != nil {
		return tokens, err
	}
	defer file.Close()

	section := ""
	scanner := bufio.NewScanner(file)
	for lineNo := 1; scanner.Scan(); lineNo++ {
		line := strings.TrimSpace(scanner.Text())
		if line == "" || strings.HasPrefix(line, "#") {
			continue
		}

		if strings.HasPrefix(line, "[") {
			end := strings.LastIndex(line, "]")
			if end < 0 {
				return nil, fmt.Errorf("%s:%d: missing ]", path, lineNo)
			}
			section = normalizeHost(unquote(strings.TrimSpace(line[1:end])))
			continue
		}

		key, value, ok := strings.Cut(line, "=")
		if !ok {
			return nil, fmt.Errorf("%s:%d: expected key = value", path, lineNo)
		}
		if strings.TrimSpace(key) == "token" && section != "" {
			tokens[section] = unquote(strings.TrimSpace(value))
		}
	}

	return tokens, scanner.Err()
}

func normalizeHost(host string) string {
	if strings.Contains(host, "://") {
		if u, err := url.Parse(host); err == nil {
			host = u.Host
		}
	}

	return strings.ToLower(strings.TrimSuffix(host, "/"))
}

func unquote(value string) string {
	for _, quote := range []string{`"`, `'`} {
		if strings.HasPrefix(value, quote) {
			if end := strings.Index(value[1:], quote); end >= 0 {
				return value[1 : end+1]
			}
		}
	}

	if before, _, found := strings.Cut(value, "#"); found {
		value = before
	}

	return strings.TrimSpace(value)
}
