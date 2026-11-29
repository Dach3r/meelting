# Browse a repository at a commit

Open **History** from the repository, a folder, or a file. Select a commit's subject or short SHA to open its diff. Select **Browse code** to inspect the repository at that revision. The history of a folder or file opens the same path when it exists at the selected commit and opens the project root otherwise. The copy button copies the full SHA. Use **Back to** the default branch or the branch selector to leave the snapshot.

## URL and resolution

The snapshot root is `/:username/repositories/:repository_slug/commits/:commit_id`. The explorer keeps tree, blob, raw, history, and archive endpoints under that path. Older `?ref=commit:<full-object-id>` links still resolve, and navigation from them uses the new paths. The selector displays a short SHA, while links carry the full ID. Folder navigation, search and previews, relative Markdown links, file history, raw files, and archive downloads use the same revision.

The bare Git repository is the source of truth. Meelting accepts a full lowercase Git object ID and verifies that it resolves to that exact commit. Repository visibility applies to every snapshot request. Invalid or unavailable commits and missing paths return HTTP 404. A branch update does not change an existing snapshot link. Git garbage collection can eventually make an unreachable commit unavailable.

## Provider references

- [GitHub permanent file links](https://docs.github.com/en/repositories/working-with-files/using-files/getting-permanent-links-to-files) use the commit ID to pin a file version.
- [GitLab Commits API](https://docs.gitlab.com/api/commits/) lists commits for a ref and retrieves individual commits by SHA.
- [Bitbucket Cloud Source API](https://developer.atlassian.com/cloud/bitbucket/rest/api-group-source/) reads directories or files by commit and path.

Meelting applies the same commit-addressed browsing model to its existing explorer and local Git repositories.

## View changes

Select a commit message in the file table, open **Changes** from a snapshot, or visit `/:username/repositories/:repository_slug/commits/:commit_id/diff`. The unified patch compares the commit with its first parent, including for merge commits. A root commit is compared with an empty tree. Use the filterable directory tree to jump to a collapsible patch. File links use a stable `#<sha256 of the repository-relative path>` fragment. Each patch shows insertion and deletion counts, old and new line numbers, and full-width change highlighting. Supported languages use the same syntax colors as the file browser. Git reports binary changes and detects renames. The page shows up to 512 KiB of patch text and indicates when the output is truncated.

Each file panel can copy the repository-relative path, show more surrounding context (20 lines per hunk), and open the file at the selected commit. Deleted files open at the first parent. For Markdown files, switch between the patch and rendered content. **Ask about this diff** prepares a question containing the selected file's patch for the clipboard. Copying it leaves the content in the browser until the user chooses where to paste it.
