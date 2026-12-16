package main

import (
	"context"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"

	"github.com/gemaraproj/go-gemara"
	"github.com/gemaraproj/go-gemara/bundle"
	"github.com/gemaraproj/go-gemara/fetcher"
	"gopkg.in/yaml.v3"
)

func scalars(v any, out map[string]bool) {
	switch t := v.(type) {
	case map[string]any:
		for _, x := range t {
			scalars(x, out)
		}
	case []any:
		for _, x := range t {
			scalars(x, out)
		}
	case nil:
	default:
		out[strings.TrimSpace(fmt.Sprint(t))] = true
	}
}

// loadAs decodes into T and returns the JSON re-encoding.
func loadAs[T any](dir, name string) ([]byte, error) {
	v, err := gemara.Load[T](context.Background(), &fetcher.File{}, filepath.Join(dir, name))
	if err != nil {
		return nil, err
	}
	return json.Marshal(v)
}

func load(dir, name string) ([]byte, error) {
	data, err := os.ReadFile(filepath.Join(dir, name))
	if err != nil {
		return nil, err
	}
	t, err := gemara.DetectType(data)
	if err != nil {
		return nil, err
	}
	switch t {
	case gemara.CapabilityCatalogArtifact:
		return loadAs[gemara.CapabilityCatalog](dir, name)
	case gemara.ThreatCatalogArtifact:
		return loadAs[gemara.ThreatCatalog](dir, name)
	case gemara.ControlCatalogArtifact:
		return loadAs[gemara.ControlCatalog](dir, name)
	case gemara.EvaluationLogArtifact:
		return loadAs[gemara.EvaluationLog](dir, name)
	}
	return nil, fmt.Errorf("unhandled type %q", t)
}

func partA(dir string, files []string) {
	fmt.Println("== A. gemara.Load of each artifact, then compare every scalar value in the source YAML with the decoded struct (re-encoded as JSON)")
	fmt.Println("   gemara.SchemaVersion =", gemara.SchemaVersion)
	for _, f := range files {
		out, err := load(dir, f)
		if err != nil {
			fmt.Printf("   %-28s LOAD ERROR: %v\n", f, err)
			continue
		}
		raw, _ := os.ReadFile(filepath.Join(dir, f))
		var src any
		_ = yaml.Unmarshal(raw, &src)
		vals := map[string]bool{}
		scalars(src, vals)
		js := string(out)
		var missing []string
		for v := range vals {
			enc, _ := json.Marshal(v)
			if !strings.Contains(js, strings.Trim(string(enc), `"`)) {
				missing = append(missing, v)
			}
		}
		sort.Strings(missing)
		fmt.Printf("   %-28s loaded OK; %d scalar values in source, %d not found in decoded output\n", f, len(vals), len(missing))
		for _, m := range missing {
			if len(m) > 70 {
				m = m[:70] + "..."
			}
			fmt.Printf("      missing: %q\n", m)
		}
	}
}

func mutate(dir, src, dst string, f func(string) string) string {
	raw, _ := os.ReadFile(filepath.Join(dir, src))
	_ = os.WriteFile(filepath.Join(dir, dst), []byte(f(string(raw))), 0o600)
	return dst
}

func partB(dir string) {
	fmt.Println("\n== B. Does Load reject things that cue vet rejects or accepts? (mutated copies in a scratch dir)")
	type tc struct{ name, src, dst string; fn func(string) string }
	cases := []tc{
		{"unknown top-level field", "control-catalog.yaml", "b1.yaml", func(s string) string { return "bogus-field: UNKNOWN_FIELD_MARKER\n" + s }},
		{"unknown nested field", "control-catalog.yaml", "b2.yaml", func(s string) string { return strings.Replace(s, "    objective:", "    surprise: UNKNOWN_FIELD_MARKER\n    objective:", 1) }},
		{"state typo (Drfat)", "control-catalog.yaml", "b3.yaml", func(s string) string { return strings.Replace(s, "state: Draft", "state: Drfat", 1) }},
		{"result not in enum (Maybe)", "evaluation-log-main.yaml", "b4.yaml", func(s string) string { return strings.Replace(s, "\nresult: Failed", "\nresult: Maybe", 1) }},
		{"missing required field (description)", "capabilities.yaml", "b5.yaml", func(s string) string { return strings.Replace(s, "  description: >\n    One slice", "  zzz: >\n    One slice", 1) }},
		{"entry-id AR99 (dangling)", "evaluation-log-main.yaml", "b6.yaml", func(s string) string { return strings.Replace(s, "CTRL01.AR01\n        description", "CTRL01.AR99\n        description", 1) }},
		{"aggregate Passed over Failed", "evaluation-log-main.yaml", "b7.yaml", func(s string) string { return strings.Replace(s, "\nresult: Failed", "\nresult: Passed", 1) }},
		{"wrong type (version: [1])", "capabilities.yaml", "b8.yaml", func(s string) string { return strings.Replace(s, `version: "0.1.0"`, "version: [1]", 1) }},
		{"gemara-version 9.9.9", "capabilities.yaml", "b9.yaml", func(s string) string { return strings.Replace(s, `"1.6.0"`, `"9.9.9"`, 1) }},
	}
	for _, c := range cases {
		dst := mutate(dir, c.src, c.dst, c.fn)
		out, err := load(dir, dst)
		if err != nil {
			e := err.Error()
			if len(e) > 110 {
				e = e[:110] + "..."
			}
			fmt.Printf("   %-38s REJECTED by Load: %s\n", c.name, e)
		} else {
			extra := ""
			if strings.Contains(c.name, "unknown") {
				extra = fmt.Sprintf("; marker value present in decoded output: %v", strings.Contains(string(out), "UNKNOWN_FIELD_MARKER"))
			}
			fmt.Printf("   %-38s accepted by Load%s\n", c.name, extra)
		}
	}
}

func assemble(dir, name string, opts ...bundle.AssembleOption) {
	data, err := os.ReadFile(filepath.Join(dir, name))
	if err != nil {
		fmt.Println("   read error:", err)
		return
	}
	t, _ := gemara.DetectType(data)
	a := bundle.NewAssembler(&fetcher.URI{BasePath: dir})
	b, err := a.Assemble(context.Background(), bundle.Manifest{GemaraVersion: "v1.6.0"}, bundle.File{Name: name, Type: t.String(), Data: data}, opts...)
	if err != nil {
		e := err.Error()
		if len(e) > 160 {
			e = e[:160] + "..."
		}
		fmt.Printf("   %-28s ERROR: %s\n", name, e)
		return
	}
	var imps []string
	for _, f := range b.Imports {
		imps = append(imps, f.Name)
	}
	fmt.Printf("   %-28s OK; imports=%v warnings=%d\n", name, imps, len(b.Warnings))
	for _, art := range b.Manifest.Artifacts {
		fmt.Printf("      manifest: %s (%s, role=%s) depends on %v\n", art.Name, art.ID, art.Role, art.Dependencies)
	}
}

func partC(dir string, files []string) {
	fmt.Println("\n== C. bundle.Assemble on each artifact (fetcher.URI with BasePath = the artifact folder)")
	for _, f := range files {
		assemble(dir, f)
	}
	fmt.Println("\n== C2. Same threat catalog, but each mutation of what it points at")
	m := func(name string, fn func(string) string) {
		d := mutate(dir, "threats.yaml", name, fn)
		assemble(dir, d)
	}
	fmt.Print("   [threat -> CAP77 (entry does not exist)]\n"); m("c1.yaml", func(s string) string { return strings.Replace(s, "reference-id: GEMARA.DOGFOOD.CAP01\n    ", "reference-id: GEMARA.DOGFOOD.CAP77\n    ", 1) })
	fmt.Print("   [mapping-reference url -> missing file]\n"); m("c2.yaml", func(s string) string { return strings.Replace(s, "file://./capabilities.yaml", "file://./does-not-exist.yaml", 1) })
	fmt.Print("   [imports reference-id not declared in mapping-references]\n"); m("c3.yaml", func(s string) string { return strings.Replace(s, "  - reference-id: GEMARA.DOGFOOD.CAP\n    entries", "  - reference-id: GEMARA.DOGFOOD.NOPE\n    entries", 1) })
	fmt.Print("   [legacy url form file:./capabilities.yaml (single colon)]\n"); m("c4.yaml", func(s string) string { return strings.Replace(s, "file://./capabilities.yaml", "file:./capabilities.yaml", 1) })
	fmt.Print("   [url removed (URL-less reference)]\n"); m("c5.yaml", func(s string) string { return strings.Replace(s, `      url: "file://./capabilities.yaml"`+"\n", "", 1) })
}

func main() {
	src := os.Args[1]
	tmp, _ := os.MkdirTemp("", "goload")
	defer os.RemoveAll(tmp)
	files := []string{"capabilities.yaml", "threats.yaml", "control-catalog.yaml", "evaluation-log-main.yaml", "evaluation-log-pr751.yaml"}
	for _, f := range files {
		b, _ := os.ReadFile(filepath.Join(src, f))
		_ = os.WriteFile(filepath.Join(tmp, f), b, 0o600)
	}
	partA(tmp, files)
	partB(tmp)
	partC(tmp, files)
}
