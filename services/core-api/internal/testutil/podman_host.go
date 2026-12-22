package testutil

import (
	"os"
	"path/filepath"
	"runtime"
)

func init() {
	configurePodmanForTestcontainers()
}

// configurePodmanForTestcontainers points the Docker-compatible client at
// Podman when DOCKER_HOST is unset. Tests still honour POSTGRES_DSN first.
func configurePodmanForTestcontainers() {
	if os.Getenv("TESTCONTAINERS_RYUK_DISABLED") == "" {
		_ = os.Setenv("TESTCONTAINERS_RYUK_DISABLED", "true")
	}
	if os.Getenv("DOCKER_HOST") != "" {
		return
	}
	if runtime.GOOS == "windows" {
		for _, pipe := range []string{
			`\\.\pipe\podman-machine-default`,
			`\\.\pipe\docker_engine`,
		} {
			f, err := os.Open(pipe)
			if err == nil {
				_ = f.Close()
				_ = os.Setenv("DOCKER_HOST", "npipe:////./pipe/"+filepath.Base(pipe))
				return
			}
		}
		return
	}
	var socks []string
	if xdg := os.Getenv("XDG_RUNTIME_DIR"); xdg != "" {
		socks = append(socks, filepath.Join(xdg, "podman", "podman.sock"))
	}
	socks = append(socks, "/run/podman/podman.sock")
	for _, sock := range socks {
		if st, err := os.Stat(sock); err == nil && !st.IsDir() {
			_ = os.Setenv("DOCKER_HOST", "unix://"+sock)
			return
		}
	}
}
