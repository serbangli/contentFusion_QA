# CF-10342 manual test scenario

Symlinks committed in a project must never expose files from the server. Covers the history download (documents-storage) and the task executor (validation, translation, publishing).

Fix: https://jira.sync.ro/browse/CF-10342. Jira hint: "check that the described scenario no longer reproduces".

## Setup

1. Use a build with the fix. Compare with an older build (9.1 or earlier) if you want to see the leak first.
2. In a Git clone of a test project, commit these links on the main branch. This works on Windows (Git Bash) because it stores the link in Git without creating a file on disk, so the target does not have to exist. Use targets that exist on the **server** (Linux), not on your machine:

   ```bash
   addlink() { # addlink <path> <target>
     git update-index --add --cacheinfo 120000,"$(printf '%s' "$2" | git hash-object -w --stdin)","$1"
   }
   addlink leak-file /etc/os-release          # absolute file outside the project
   addlink leak-dir /etc                      # absolute directory outside the project
   addlink broken /nonexistent                # missing target
   addlink relative topics/first-topic.dita   # relative target inside the project
   git commit -m "symlinks" && git push
   ```

   Check with `git ls-files -s leak-file leak-dir broken relative`: each line must start with `120000`.
   Do not `git checkout`/`git reset --hard` these paths on Windows afterwards, or Git writes them as text files and may show them as modified. If that happens, run `git update-index --assume-unchanged` on them or re-clone.
   On Linux or macOS plain `ln -s <target> <name>` also works.
3. Optional second project "Other" with a topic marked `CONFIDENTIAL`, plus a link to its server path (for example `/projects_dir/...`).
4. Create a review task on the test project (so its branch holds the links).

## 1. Download with history (main bug)

1. Open the task, then download it with history (`/history`).
2. Unzip it and inspect with `ls -l`, `cat`.

Expected:
- `leak-file`, `leak-dir`, `broken` and `relative` are small files that contain only the link text (`/etc/os-release`, `/etc`, `/nonexistent`, `topics/first-topic.dita`).
- No content of `/etc/os-release`, no `/etc` directory tree, and no files of the "Other" project anywhere in the ZIP.
- The download succeeds although `broken` points to nothing (before the fix: `FileNotFoundException`).
- ZIP size is small (before the fix, a link to a project directory pulled in the whole repository).

## 2. Unzipped repository stays clean

1. In the unzipped folder run `git status`.

Expected: clean, with no "typechange" entries for the four links (`core.symlinks=false` in `.git/config`).

2. Run `git log -p -- relative` or `git ls-files -s`.

Expected: the links keep mode `120000` in the index.

## 3. Task whose file was saved over a link

1. In the task, save content into `relative` through the editor, then download with history.

Expected: the download completes (no `File name too long`). Known open issue CF-10467 covers the stored mode, so note any difference rather than failing here.

## 4. Task executor: validation

1. Add a Schematron rule file to the project that reads `leak-file` by relative path, and run validation.

Expected: the validation report does not contain the text of `/etc/os-release` or of another project's files. The link is plain text in the clone.

## 5. Task executor: translation and touch jobs

1. Run a translation job on the project.
2. Download or open the job result.

Expected:
- The result does not list the links as changed.
- The result ZIP contains no content from outside the project.
- After import, the workspace still shows the links as unchanged text files.

## 6. Task executor: publishing template folder

1. Commit a publishing template folder as a symlink to a directory outside the project (for example `/tmp`).
2. Publish with that template.

Expected: the template folder is plain text, so the publication does not read the target directory. It fails or ignores the template instead of using the outside files.

## 7. Cached clone reuse (the executor already has a clone)

1. Run a job on the project with a build before the fix so the executor caches a clone with real links.
2. Upgrade to the fixed build and run a job again on the same project.

Expected: the reused clone is converted, so the links are text files and nothing leaks. If conversion fails, the job fails or the clone is rebuilt. It never runs on real links.

## 8. Submodules

1. Add a submodule whose repository contains the same links, then repeat sections 1, 4 and 5.

Expected: the links of the submodule are also plain text.

## 9. Regression checks

- A normal task, a project backup and a hosted-repo backup still download and open.
- A task with nested folders and no links downloads as before, with identical content.
- Validation, translation and publishing on a project without links behave as before.

## Notes on scope

- Versions 3.0 to 9.1 are not fixed. Only master (10.0) and 9.2 carry the fix.
- Open from review: the failed-conversion fail-open path (section 7) and the 9.2 submodule cases (section 8) were still under review on 16 Dec, so test them first.
