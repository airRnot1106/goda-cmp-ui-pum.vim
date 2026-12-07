package pum_test

import (
	"bytes"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
	"time"
)

func TestScript(t *testing.T) {
	pum := os.Getenv("GODA_CMP_PUM")
	if pum == "" {
		t.Skip("GODA_CMP_PUM names no checkout of pum.vim")
	}
	root, err := filepath.Abs("../../..")
	if err != nil {
		t.Fatal(err)
	}
	script := filepath.Join(root, "ext/ui/pum/testdata/test.vim")
	src, err := os.ReadFile(script)
	if err != nil {
		t.Fatal(err)
	}
	for ed, args := range map[string][]string{
		"vim":  {"--not-a-term", "-T", "xterm"},
		"nvim": {"--headless"},
	} {
		path, err := exec.LookPath(ed)
		if err != nil {
			t.Logf("no %s", ed)
			continue
		}
		if v, err := exec.Command(path, "--version").Output(); err != nil || !strings.HasPrefix(string(v), strings.ToUpper(ed)+" ") {
			t.Logf("%s is not %s", path, ed)
			continue
		}
		for _, m := range regexp.MustCompile(`(?m)^function! s:(test_\w+)`).FindAllSubmatch(src, -1) {
			name := string(m[1])
			t.Run(ed+"/"+name, func(t *testing.T) {
				out := filepath.Join(t.TempDir(), "errors")
				cmd := exec.Command(path, append(args, "-u", script, "-i", "NONE", "-n")...)
				cmd.Env = append(os.Environ(), "ROOT="+root, "PUM="+pum, "TEST="+name, "OUT="+out)
				// Vim exits when its input ends.
				if _, err := cmd.StdinPipe(); err != nil {
					t.Fatal(err)
				}
				cmd.Stdout = new(bytes.Buffer)
				if err := cmd.Start(); err != nil {
					t.Fatal(err)
				}
				timer := time.AfterFunc(10*time.Second, func() { cmd.Process.Kill() })
				defer timer.Stop()
				err := cmd.Wait()
				b, _ := os.ReadFile(out)
				if string(b) != "ran\n" {
					t.Errorf("%v\n%s", err, b)
				}
			})
		}
	}
}
