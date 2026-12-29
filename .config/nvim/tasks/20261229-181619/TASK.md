# Buffer IP fails to display display_name correctly

- STATUS: CLOSED
- PRIORITY: 100
- TAGS: fixme,IP,buffer

For example, when multiple files of the same name in different directory are opened, the buffer fails to find/compute the jonction point where the path diverge.

It should be like the sorta pseudo-code below:

```
# path_a := "/home/user/path_a/to/file.md";
path_a := "file.md/to/path_a/user/home";
# path_b := "/home/user/path_b/to/file.md";
path_b := "file.md/to/path_b/user/home";

resolve_forking_path :: (path_a: String, path_b: String) -> (res_a: String, res_b: String, found_fork: Bool) {
    found_fork := false;
    resolved_path_a := ""
    resolved_path_b := ""
    while path_a.count > 0 {
        view_a := split_by_sep(path_a, '/'); # 1: file.md, 2: to, 3: path_a
        while path_b.count > 0 {
            view_b := split_by_sep(path_b, '/'); # 1: file.md, 2: to, 3: path_b
            if view_a == view_b { # 1: file.md, 2: to
                if resolved_path_a.count == 0 {
                    resolved_path_a += view_a;
                } else if resolved_path_b.count == 0 { # 1: file.md, 2: to
                    resolved_path_b += view_a;
                } else {
                    resolved_path_a += "/" + view_a
                    resolved_path_b += "/" + view_a
                }
            } else { # 3: path_a != 3: path_b
                found_fork = true;
                resolved_path_a += "/" + view_a
                resolved_path_b += "/" + view_b
            }
        }
    }

    return (resolved_path_a, resolved_path_b, found_fork)
}
```

---

Fix: AI made it real and "kinda" based. I mean, it's really cool once I got to understand the thing.
     For each buffer, you take its full path and split it by '/' into parts.
     You group each buffer path by their basename, that is, the last item in the parts.
     For each group, and each items of said group, look at the combined parts by a suffix that increments.
     Compare two different combined parts and if they fork, you find the minimal suffix and add that combined part to the current item.
