package main

import (
	"fmt"
	"io"
	"net/http"
	"time"
)

const maxBodyBytes = 10 << 20

var httpClient = &http.Client{
	Timeout: 30 * time.Second,
	CheckRedirect: func(req *http.Request, via []*http.Request) error {
		if req.URL.Host != via[0].URL.Host {
			return http.ErrUseLastResponse
		}

		return nil
	},
}

func apiGet(t *target, token, path, accept string) ([]byte, error) {
	req, err := http.NewRequest(http.MethodGet, t.Base+path, nil)
	if err != nil {
		return nil, err
	}
	req.Header.Set("PRIVATE-TOKEN", token)
	req.Header.Set("User-Agent", userAgent())
	req.Header.Set("Accept", accept)

	resp, err := httpClient.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()

	body, err := io.ReadAll(io.LimitReader(resp.Body, maxBodyBytes))
	if err != nil {
		return nil, err
	}
	if resp.StatusCode/100 != 2 {
		return body, fmt.Errorf("GET %s returned %s", path, resp.Status)
	}

	return body, nil
}

func userAgent() string {
	return "gisia-cli/" + version
}
