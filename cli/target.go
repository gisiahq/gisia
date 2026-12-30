package main

import (
	"errors"
	"fmt"
	"net/url"
	"os"
	"strconv"
	"strings"
)

var itemSegments = map[string]string{
	"issues":         "Issue",
	"merge_requests": "MergeRequest",
	"epics":          "Epic",
}

type target struct {
	Base      string
	Host      string
	Namespace string
	Type      string
	Segment   string
	IID       int
	ItemPath  string
}

func resolveTarget(args []string) (*target, error) {
	if len(args) > 1 {
		return nil, fmt.Errorf("expected one URL, got %d arguments", len(args))
	}

	raw := os.Getenv("GISIA_URL")
	if len(args) == 1 {
		raw = args[0]
	}
	if raw == "" {
		return nil, errors.New("pass a URL or set GISIA_URL")
	}

	return parseTarget(raw)
}

func parseTarget(raw string) (*target, error) {
	u, err := url.Parse(strings.TrimSpace(raw))
	if err != nil {
		return nil, fmt.Errorf("invalid URL %q: %w", raw, err)
	}
	if (u.Scheme != "http" && u.Scheme != "https") || u.Host == "" {
		return nil, fmt.Errorf("invalid URL %q: must start with http:// or https://", raw)
	}

	host := strings.ToLower(u.Host)
	t := &target{
		Base: u.Scheme + "://" + host,
		Host: host,
	}

	namespace, item, _ := strings.Cut(u.Path, "/-/")
	t.Namespace = strings.Trim(namespace, "/")
	t.ItemPath = strings.Trim(item, "/")

	segments := strings.Split(t.ItemPath, "/")
	if len(segments) >= 2 {
		if typ, ok := itemSegments[segments[0]]; ok {
			if iid, err := strconv.Atoi(segments[1]); err == nil && iid > 0 {
				t.Type = typ
				t.Segment = segments[0]
				t.IID = iid
			}
		}
	}

	return t, nil
}

func (t *target) itemURL() string {
	return fmt.Sprintf("%s/%s/-/%s/%d", t.Base, t.Namespace, t.Segment, t.IID)
}
