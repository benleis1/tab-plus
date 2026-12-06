# tab

Author: Benjamin Leis
Version: 0.1.0
Package-Requires: ((emacs "29.1"))
Keywords: convenience, frames

```
| |_ __ _| |__        _ __ | |_   _ ___
| __/ _` | '_ \ _____| '_ \| | | | / __|
| || (_| | |_) |_____| |_) | | |_| \__ \
 \__\__,_|_.__/      | .__/|_|\__,_|___/
                     |_|x
```

# Commentary:

![Screenshot](images/tabs.png)

Browser-style tabs for buffers, plus lightweight "views" (named buffer lists with their own
window layout), built on the stock `tab-line'.

## Quick start

Requirements:
- Emacs 29.1 or later, preferably a graphical one. The buttons are images; a terminal gets
  plain text fallbacks.
- modus-themes loaded (built in since Emacs 30).  The filter button takes its color from it.
- A Nerd Font symbols font for the git-modified marker (U+F448), or set
  `tab-plus-git-modified-marker` to something else.
- Optional: ghostel

With Elpaca (`:files` must include the PNG images):

```elisp
(use-package tab-plus
  :ensure (:host github :repo "benleis1/tab-plus" :files (:defaults "*.png"))
  :config
  (tab-plus-mode 1)                           ; loading alone changes nothing
  :bind (("C-<tab>"   . tab-line-switch-to-next-tab)   ; tab-plus defines no bindings
         ("C-S-<tab>" . tab-line-switch-to-prev-tab)
         ("s-]"       . tab-plus-next-view)
         ("s-["       . tab-plus-prev-view)))
```

With built-in `use-package` on Emacs 30 or later:

```elisp
(use-package tab-plus
  :vc (:url "https://github.com/benleis1/tab-plus" :rev :newest)
  :config
  (tab-plus-mode 1)
  :bind (("C-<tab>"   . tab-line-switch-to-next-tab)
         ("C-S-<tab>" . tab-line-switch-to-prev-tab)
         ("s-]"       . tab-plus-next-view)
         ("s-["       . tab-plus-prev-view)))
```

## Behavior

Most behaviors are modelled after tabs in the browser or in a terminal.
1. Tabs are the primary source of truth - when closed the buffer is killed unless its in another view.
2. Tabs don't auto rearrange and new ones are added on the right.
3. You can drag tabs to reorder them (or reorder by most recent use).
4. Only file buffers are tracked, plus the modes in `tab-plus-white-list-modes`
   (terminals and scratch-like buffers by default).
5. The close button only shows on the active tab.
6. Only the active tab is colorized.

I use tab-line as a starting point rather than tab-bar because I want tabs in the "main" window
and not on the sidebar ones and I'm buffer oriented rather than workspace oriented. I also only
want the tabs to be visible on the active focus window.

## Filtering and groups

![Filtering](images/tabs-filter.png)

Click the funnel at the left of the tab line to swap the tabs for a row of filter buttons.
Picking one returns to the tabs, now limited to that group:
- *Project*: buffers in the current buffer's project (only offered inside a project).
- *Files*: buffers visiting a file.
- *All*: every tracked buffer.
- *Modified*: modified file buffers (only offered when there are any).
- One button per major-mode category, from `tab-line-tabs-buffer-group-name`.
- *Views*: switches the row to the list of views (below).

The selected group generally follows you as you switch buffers.

## Git and modified file integration

A tab for a file with unsaved changes shows a dot after its name (red on the active tab, gray
otherwise).  A tab for a file that differs from git shows a pencil glyph (cyan on the active tab,
gray otherwise).  A file with unresolved merge conflicts shows a merge glyph (orange on the active
tab, gray otherwise).  Git state is cached for two minutes per buffer.

Details worth knowing:
- Only one marker shows.  Unsaved changes win over the git marker, so a file that is both
  edited in the buffer and modified in git shows the dot.
- The pencil appears only for file buffers with uncommitted changes to tracked files (staged or
  not).  Untracked and ignored files get no marker, nor do files outside a git repository or in
  a deleted directory.
- The check is an asynchronous `git status` per buffer.  Redisplay only reads the cache and
  starts a refresh when it is older than two minutes (and after every save), so a slow repository never blocks the tab
  line; the tabs redraw when a refresh finishes with a changed state.  Until the first result
  arrives, or after a change made outside Emacs (a commit, say), a tab can show stale state.
- The markers are user options (`tab-plus-modified-marker`, `tab-plus-git-modified-marker`,
  `tab-plus-git-needs-merge-marker`).

## Views

A view is a buffer list plus a window layout, similar to a tab-bar tab.  The list of views is
global, and each frame selects one of them.  Any view can be closed or renamed except that
the last remaining view can't be closed.  A new view starts with just `*scratch*`.  Click
*Views* in the filter row to see the views, click one to switch to it, or click `+' to create
another.  Right-click a view and choose *Rename View* to rename it.

## Tear off tabs

In the views list, right-click a view and choose *Tear Off View* (offered when there is more
than one view) to show it in a new frame named after the view, in the filter group the window
was using.  A frame that was showing that view switches to the previous one.

Drag a tab out of the frame to tear it off into a new frame, which gets its own view named
"tear off[N]" (removed when that frame closes).  Drop it on a window of another frame to move it
there instead.  Dropping on blank space in the tab line moves a tab to the end.

## Desktop integration

Views, their window layouts and the frame's selected view are saved with `desktop-save` and
rebuilt by `desktop-read`, as is the filter group (Project, Files, ...) each window had
selected.  With `tab-plus-desktop-save-views-only` (the default) buffers that never joined a
view are left out of the desktop file.  ghostel terminals are restored too;
run `M-x tab-plus-repin-buffer` in a terminal (or set `tab-plus-pinned-project` from code) to
keep it in its project group after you `cd`; see "Pinning a buffer to a project" below.

## Commands

| Command | What it does |
|---|---|
| tab-plus-mode | Enable or disable everything. |
| tab-plus-next-view, tab-plus-prev-view | Cycle through views. |
| tab-plus-switch-view-by-name | Pick a view with completion. |
| tab-plus-new-view, tab-plus-prompt-new-view | Create a view; the second prompts in a child frame. |
| tab-plus-close-view-by-name | Close a view (the buffers stay open). |
| tab-plus-rename-view | Rename a view. |
| tab-plus-list-views | Return the view names. |
| tab-plus-reorder-buffers-by-usage | Sort the view's tabs by most recent use. |
| tab-plus-select-filter-button | What the funnel does; toggles the filter row. |
| tab-plus-repin-buffer | Pin the current buffer to a project root you choose. |
| tab-plus-dump-state | Debug: show frames, views and group membership in `*tab-plus-state*`. |

Right-clicking a tab (when the filter row isn't showing) offers Close, Shift Left, Shift Right,
Tear Off Window, Copy Path and Reorder tabs by usage.  Those commands read the clicked tab from
the mouse event, so use the menu rather than `M-x'.

Use the stock `tab-line-switch-to-next-tab` and `tab-line-switch-to-prev-tab` to move between
tabs from the keyboard.

## Pinning a buffer to a project

The *Project* filter group shows the buffers whose file (or, for non-file buffers,
default-directory) lies under the project root of the current buffer.  A terminal therefore
drops out of its project as soon as you `cd` elsewhere.  `M-x tab-plus-repin-buffer' prompts for
a directory and sets the buffer-local `tab-plus-pinned-project` to it.  A pinned buffer belongs
to exactly the pinned project, wherever its default-directory is now (and to no other).
The pin lasts for the life of the buffer; tab-plus does not save it in the desktop file, so
restore it yourself if you need it back.  Pinned buffers are marked "(pinned)" in
`tab-plus-dump-state`.  To clear a pin, evaluate `(setq tab-plus-pinned-project nil)' in the
buffer.

## Related projects

List projects that belong together in `tab-plus-related-projects-file' (default
`~/.emacs.d/related-projects.eld'), one group per list:

    (("~/dev/app/" "~/dev/app-docs/")
     ("~/dev/lib/" "~/dev/lib-examples/" "~/dev/lib-site/"))

While the *Project* filter is on for any project in a group, it shows the buffers of every
project in that group.  The file is re-read whenever it changes.  `M-x tab-plus-relate-projects'
edits it for you: it ties the projects you pick together, merging every existing group that
contains any of them (relating a project of {a} to one of {b} yields {a+b}; {c}, {d} stay).

## Mouse and keyboard

tab-plus defines no default key bindings of its own because it runs in all modes, so most tab
actions are on the mouse driven.

| Where | Gesture | Result |
|---|---|---|
| A tab | Click | Select the buffer. |
| A tab | Middle click | Close the tab. |
| A tab | Right click | Context menu (Close, Shift Left/Right, Tear Off Window, Copy Path, Reorder). |
| A tab | Drag onto another tab | Move the tab to that tab's position; dropping on blank tab line space moves it to the end. |
| A tab | Drag out of the frame | Tear it off into a new frame with its own view. |
| A tab | Drag onto a window in another frame | Move the buffer to that window. |
| The x on the active tab | Click | Close the tab. |
| `<' and `>' at the ends | Click | Scroll the tabs when they don't all fit. |
| Funnel (left end) | Click | Toggle the filter row. |
| Filter row button | Click | Show that group; *Views* switches to the list of views. |
| `+' in the views list | Click | Create a view; prompts in the header line. |
| A view in the views list | Click | Switch to it. |

Keyboard use is limited to `tab-line-switch-to-next-tab` and `tab-line-switch-to-prev-tab` (bind
them yourself, see Quick start) and the view commands in the table above. To reorder without the
mouse use `tab-plus-reorder-buffers-by-usage`.

## Customization

All options are in the `tab-plus` customization group (`M-x customize-group RET tab-plus RET'),

| Option | Default | Purpose |
|---|---|---|
| `tab-plus-exclude-modes | help, compilation, ediff, treemacs, ... | Major modes that never show a tab line.  dape-*-mode modes are added automatically. |
| `tab-plus-white-list-modes | text-mode, lisp-interaction-mode, messages-buffer-mode, ghostel-mode, eshell-mode | Non-file modes that still get a tab. |
| tab-plus-white-list-buffer-names | nil | Non-file buffers, by name, that still get a tab. |
| tab-plus-modified-marker | a filled circle | Marker for unsaved changes. |
| tab-plus-git-modified-marker | U+F448 (a text fallback in terminals) | Marker for files modified in git. |
| tab-plus-git-needs-merge-marker | U+F419 (a text fallback in terminals) | Marker for files with merge conflicts. |
| tab-plus-desktop-save-views-only | t | Only save buffers that are in a view. |
| tab-plus-buffer-name-functions | nil | Per-major-mode tab name functions; add with `tab-plus-register-buffer-name-function'. |
| tab-plus-pinned-project | nil | Buffer-local project root override for non-file buffers; normally set with `tab-plus-repin-buffer'. |

For example, a custom tab name for terminals:

```elisp
(tab-plus-register-buffer-name-function
 'eshell-mode (lambda (name _buffer) (concat "$ " name)))
```

## Debugging with `tab-plus-dump-state`

`M-x tab-plus-dump-state' opens `*tab-plus-state*`, a read-only report of everything tab-plus
knows.  Include it in bug reports.  It has three parts:
- *Frames*: each frame, its selected view, and per window the buffer, whether it shows
  tabs, groups (filter row) or views, the selected group, the project root, and the tabs
  currently shown.  `*' marks the selected frame and window.
- *Views*: each view with its buffers.  Per buffer: the groups it is in, whether it is
  tracked (gets a tab at all), its major mode, file and project root, and "(pinned)" if
  `tab-plus-pinned-project` is set.  `<dead buffer>' means the buffer was killed but is still
  listed.
- *Trackable buffers in no view*: buffers that qualify for a tab but belong to no view.

Example, from a session with three buffers in the default view:

```
== Frames (1) ==
* F1: view "default" (index nil)
    * #<window 1 on *scratch*>  buffer=*scratch*  mode=tabs  group=nil  project=/Users/me/emacs-init/
      shown tabs: tab-plus.el, README.md, *scratch*

== Views (1) ==

[default]  3 buffer(s)
  tab-plus.el                      groups=Files,Project  tracked=yes
    mode=emacs-lisp-mode  file=/Users/me/emacs-init/lisp/tab-plus.el
    project=/Users/me/emacs-init/
  README.md                        groups=Files,Project,Modified  tracked=yes
    mode=fundamental-mode  file=/Users/me/emacs-init/lisp/README.md
    project=/Users/me/emacs-init/
  *scratch*                        groups=Project  tracked=yes
    mode=lisp-interaction-mode  file=-
    project=/Users/me/emacs-init/

== Trackable buffers in no view (1) ==
  *Messages*
```

Here README.md is in the *Modified* group because it has unsaved changes.  A view index of
`nil' means the frame has not selected a view yet and is showing the first one.

## Limitations

- Tear-off and cross-frame drag rely on absolute pointer positions and have only been tried on
  macOS with a graphical Emacs.
- Terminal (`-nw') use gets text fallbacks only for some glyphs.
- Views are only partly per-frame: the view list is global.

## Troubleshooting

**A buffer has no tab.**  A buffer gets a tab only if it visits a file, its major mode is in
`tab-plus-white-list-modes`, or its name is in `tab-plus-white-list-buffer-names`.  To track,
say, Dired buffers: `(add-to-list 'tab-plus-white-list-modes 'dired-mode)'.  Otherwise check
whether the buffer is in another view or hidden by the selected filter group (switch to *All*),
and run `tab-plus-dump-state`: `tracked=no` means the rules above exclude it.

**There is no tab line in a window.**  Only the selected window shows its tab line, and windows
in a mode listed in `tab-plus-exclude-modes` never do.  That list is copied into
`tab-line-exclude-modes` when the mode is enabled, so after changing it run
`M-x tab-plus-mode' twice (off, then on).

**The close button or filter funnel is missing or garbled.**  A terminal Emacs can't show
images at all, so it relies on text fallbacks.  With Elpaca, check the recipe's `:files`
includes `"*.png"` (see Quick start) and rebuild the package.

**The git marker shows as an empty box or nothing.**  The default glyph (U+F448) needs a Nerd
Font symbols font.  Install one, or choose another marker:
`(setopt tab-plus-git-modified-marker "*")'.  No marker at all usually means the file isn't
`edited` according to `git status` (see "Git and modified file integration").

**A terminal's tab is in the wrong project group.**  Its default-directory changed; pin it
with `M-x tab-plus-repin-buffer'.

**Buffers are missing after restarting with desktop restore.**  With
`tab-plus-desktop-save-views-only` non-nil (the default), buffers that never joined a view are
not saved.  Set it to nil to fall back to desktop's normal rules.

## Credits and demo

The header-line input prompt is adapted from code by Nicolas Rougier.

Video of a recent version: https://youtu.be/7okzjW_fZGg


# Code:
<!-- markdown-toc start - Don't edit this section. Run M-x markdown-toc-refresh-toc -->
**Table of Contents**

- [tab](#tab)
- [Commentary:](#commentary)
  - [Quick start](#quick-start)
  - [Behavior](#behavior)
  - [Filtering and groups](#filtering-and-groups)
  - [Git and modified file integration](#git-and-modified-file-integration)
  - [Views](#views)
  - [Tear off tabs](#tear-off-tabs)
  - [Desktop integration](#desktop-integration)
  - [Commands](#commands)
  - [Pinning a buffer to a project](#pinning-a-buffer-to-a-project)
  - [Related projects](#related-projects)
  - [Mouse and keyboard](#mouse-and-keyboard)
  - [Customization](#customization)
  - [Debugging with `tab-plus-dump-state`](#debugging-with-tab-plus-dump-state)
  - [Limitations](#limitations)
  - [Troubleshooting](#troubleshooting)
  - [Credits and demo](#credits-and-demo)
- [Code:](#code)
  - [tab-plus--force-update](#tab-plus--force-update)
- [User options](#user-options)
- [Mode exclusions](#mode-exclusions)
  - [tab-plus--exclude-dape-modes](#tab-plus--exclude-dape-modes)
- [UI Styling](#ui-styling)
  - [tab-plus--dark-background-p](#tab-plus--dark-background-p)
  - [tab-plus--close-button](#tab-plus--close-button)
  - [tab-plus--update-close-button](#tab-plus--update-close-button)
  - [tab-plus--left-button](#tab-plus--left-button)
  - [tab-plus--right-button](#tab-plus--right-button)
  - [tab-plus-register-buffer-name-function](#tab-plus-register-buffer-name-function)
  - [tab-plus--space-tab-name](#tab-plus--space-tab-name)
- [View Support](#view-support)
  - [tab-plus-get-current-view](#tab-plus-get-current-view)
  - [tab-plus--save-view-state](#tab-plus--save-view-state)
  - [tab-plus--get-buffer-list](#tab-plus--get-buffer-list)
  - [tab-plus--set-buffer-list](#tab-plus--set-buffer-list)
  - [tab-plus-reorder-buffers-by-usage](#tab-plus-reorder-buffers-by-usage)
  - [tab-plus--get-view-by-name](#tab-plus--get-view-by-name)
  - [tab-plus-new-view](#tab-plus-new-view)
  - [tab-plus--event-object-end](#tab-plus--event-object-end)
  - [tab-plus-prompt-new-view](#tab-plus-prompt-new-view)
  - [tab-plus-list-views](#tab-plus-list-views)
  - [tab-plus-num-views](#tab-plus-num-views)
  - [tab-plus-switch-view-by-name](#tab-plus-switch-view-by-name)
  - [tab-plus-close-view-by-name](#tab-plus-close-view-by-name)
  - [tab-plus--remove-view](#tab-plus--remove-view)
  - [tab-plus-rename-view](#tab-plus-rename-view)
  - [tab-plus-next-view](#tab-plus-next-view)
  - [tab-plus-prev-view](#tab-plus-prev-view)
  - [tab-plus-switch-to-next-tab](#tab-plus-switch-to-next-tab)
  - [tab-plus-switch-to-prev-tab](#tab-plus-switch-to-prev-tab)
  - [tab-plus--buffer-mode](#tab-plus--buffer-mode)
  - [tab-plus--buffer-filter](#tab-plus--buffer-filter)
  - [tab-plus--get-filtered-buffer-list](#tab-plus--get-filtered-buffer-list)
  - [tab-plus--skip-foreign-buffer](#tab-plus--skip-foreign-buffer)
  - [tab-plus--get-buffer-from-tab](#tab-plus--get-buffer-from-tab)
  - [tab-plus-shift-tab-right](#tab-plus-shift-tab-right)
  - [tab-plus-shift-tab-left](#tab-plus-shift-tab-left)
  - [tab-plus-copy-current-filename-to-clipboard](#tab-plus-copy-current-filename-to-clipboard)
  - [tab-plus--leave-window](#tab-plus--leave-window)
  - [tab-plus--tear-off-buffer](#tab-plus--tear-off-buffer)
  - [tab-plus--close-tear-off-view](#tab-plus--close-tear-off-view)
  - [tab-plus-tear-off-tab](#tab-plus-tear-off-tab)
  - [tab-plus-tear-off-view](#tab-plus-tear-off-view)
  - [tab-plus--tab-context-menu](#tab-plus--tab-context-menu)
  - [tab-plus--buffer-in-multiple-views-p](#tab-plus--buffer-in-multiple-views-p)
  - [tab-plus--close-tab](#tab-plus--close-tab)
  - [tab-plus--close-tab-advice](#tab-plus--close-tab-advice)
- [Drag and drop support](#drag-and-drop-support)
  - [tab-plus--pointer-outside-frame](#tab-plus--pointer-outside-frame)
  - [tab-plus--window-at-pointer](#tab-plus--window-at-pointer)
  - [tab-plus--move-buffer-to-window](#tab-plus--move-buffer-to-window)
  - [tab-plus-mouse-move-tab](#tab-plus-mouse-move-tab)
- [Git State Management](#git-state-management)
  - [tab-plus--parse-git-status](#tab-plus--parse-git-status)
  - [tab-plus--git-sentinel](#tab-plus--git-sentinel)
  - [tab-plus--git-refresh](#tab-plus--git-refresh)
  - [tab-plus--git-state](#tab-plus--git-state)
  - [tab-plus--git-refresh-after-save](#tab-plus--git-refresh-after-save)
  - [tab-plus--git-marker](#tab-plus--git-marker)
- [Group and Tab Selection](#group-and-tab-selection)
  - [tab-plus--add-view-button](#tab-plus--add-view-button)
  - [tab-plus--update-tab-line-visibility](#tab-plus--update-tab-line-visibility)
  - [tab-plus--format-tab](#tab-plus--format-tab)
  - [tab-plus-select-group](#tab-plus-select-group)
  - [tab-plus--make-group-tab](#tab-plus--make-group-tab)
  - [tab-plus--make-view-category-tab](#tab-plus--make-view-category-tab)
  - [tab-plus--make-view-tab](#tab-plus--make-view-tab)
  - [tab-plus--buffer-modified-file-p](#tab-plus--buffer-modified-file-p)
  - [tab-plus--normalize-root](#tab-plus--normalize-root)
  - [tab-plus--related-project-groups](#tab-plus--related-project-groups)
  - [tab-plus--related-roots](#tab-plus--related-roots)
  - [tab-plus-relate-projects](#tab-plus-relate-projects)
  - [tab-plus--buffer-in-project-p](#tab-plus--buffer-in-project-p)
  - [tab-plus-repin-buffer](#tab-plus-repin-buffer)
  - [tab-plus--filter-buffers-by-group](#tab-plus--filter-buffers-by-group)
  - [tab-plus--find-first](#tab-plus--find-first)
  - [tab-plus--get-tabs](#tab-plus--get-tabs)
  - [tab-plus--auto-track-selected-window](#tab-plus--auto-track-selected-window)
- [Serialization](#serialization)
  - [tab-plus--tear-off-view-names](#tab-plus--tear-off-view-names)
  - [tab-plus--convert-to-persist-format](#tab-plus--convert-to-persist-format)
  - [tab-plus--serialize-views](#tab-plus--serialize-views)
  - [tab-plus--convert-from-persist-format](#tab-plus--convert-from-persist-format)
  - [tab-plus--deserialize-views](#tab-plus--deserialize-views)
  - [tab-plus--save-to-frame](#tab-plus--save-to-frame)
  - [tab-plus--rebuild-buffer-list-from-frame-params](#tab-plus--rebuild-buffer-list-from-frame-params)
  - [tab-plus--desktop-save-buffer-p](#tab-plus--desktop-save-buffer-p)
  - [tab-plus--filter-help-echo](#tab-plus--filter-help-echo)
  - [tab-plus--add-on-filter-button](#tab-plus--add-on-filter-button)
  - [tab-plus--on-theme-change](#tab-plus--on-theme-change)
  - [tab-plus-select-filter-button](#tab-plus-select-filter-button)
  - [tab-plus--quick-command-style](#tab-plus--quick-command-style)
  - [tab-plus--quick-command-read](#tab-plus--quick-command-read)
  - [tab-plus--quick-command-make-frame](#tab-plus--quick-command-make-frame)
  - [tab-plus-quick-command](#tab-plus-quick-command)
- [Debugging](#debugging)
  - [tab-plus-buffer-project-root](#tab-plus-buffer-project-root)
  - [tab-plus--buffer-groups](#tab-plus--buffer-groups)
  - [tab-plus--window-mode](#tab-plus--window-mode)
  - [tab-plus-dump-state](#tab-plus-dump-state)
- [Minor mode](#minor-mode)
  - [tab-plus--settings](#tab-plus--settings)
  - [-enable](#-enable)
  - [-disable](#-disable)
- [tab-plus.el ends here](#tab-plusel-ends-here)

<!-- markdown-toc end -->

```
(defgroup tab-plus nil
  "Overrides and extensions to `tab-line'."
  :group 'tab-line)

(require 'cl-lib)
(require 'seq)
(require 'tab-line)
```

## tab-plus--force-update
>Clear the tab-line cache and redisplay; ALL means every window.
`tab-line-force-update' only exists in Emacs 30+.

```
(defun tab-plus--force-update (all)
  "Clear the tab-line cache and redisplay; ALL means every window.
`tab-line-force-update' only exists in Emacs 30+."
  (if (fboundp 'tab-line-force-update)
      (tab-line-force-update all)
    (if all
        (walk-windows (lambda (w) (set-window-parameter w 'tab-line-cache nil))
                      'no-mini t)
      (set-window-parameter nil 'tab-line-cache nil))
    (force-mode-line-update all)))

(declare-function project-root "project")
(declare-function modus-themes-get-color-value "modus-themes")
(defvar tab-plus-mode)
```

# User options

```
(defcustom tab-plus-exclude-modes
  '(completion-list-mode treemacs-mode doc-view-mode imenu-list-major-mode ilist-plus-major-mode ediff-meta-mode ediff-mode flymake-diagnostics-buffer-mode wikimode-mode clutch-result-mode clutch-describe-mode help-mode special-mode debugger-mode compilation-mode org-agenda-mode)
  "Major modes whose buffers never show a tab line.
Installed as `tab-line-exclude-modes' while `tab-plus-mode' is enabled."
  :type '(repeat symbol)
  :group 'tab-plus)

(defcustom tab-plus-white-list-modes
  '(text-mode lisp-interaction-mode messages-buffer-mode ghostel-mode eshell-mode)
  "List of modes that will be tracked even if the buffer is not a file."
  :type '(repeat symbol)
  :group 'tab-plus)

(defcustom tab-plus-white-list-buffer-names nil
  "List of buffer names that will be tracked even if the buffer is not a file."
  :type '(repeat string)
  :group 'tab-plus)

(defcustom tab-plus-modified-marker "⏺"
  "Marker shown after the name of a file tab with unsaved changes."
  :type 'string
  :group 'tab-plus)

(defcustom tab-plus-git-modified-marker (if window-system "" "◨")
  "Marker shown after the name of a file tab that differs from git.
The default needs a Nerd Font symbols font in a graphical Emacs."
  :type 'string
  :group 'tab-plus)

(defcustom tab-plus-git-needs-merge-marker (if window-system "" "⚠")
  "Marker shown after the name of a file tab with unresolved merge conflicts.
The default needs a Nerd Font symbols font in a graphical Emacs."
  :type 'string
  :group 'tab-plus)

(defcustom tab-plus-buffer-name-functions nil
  "Alist of (MAJOR-MODE . FUNCTION) used to transform tab names.
FUNCTION is called with the buffer name and the buffer, and returns the
full text to display for the tab (icons and status included, without the
surrounding padding).  Use `tab-plus-register-buffer-name-function' to add
entries."
  :type '(alist :key-type symbol :value-type function)
  :group 'tab-plus)

(defcustom tab-plus-pinned-project nil
  "Project root that overrides the detected project of a buffer.
Buffer-local; meant for buffers that have no project of their own, such as
terminals.  See `tab-plus-repin-buffer'."
  :type '(choice (const :tag "None" nil) directory)
  :local t
  :group 'tab-plus)

(defcustom tab-plus-related-projects-file
  (locate-user-emacs-file "related-projects.eld")
  "File listing groups of related project roots.
It holds one readable Lisp list of lists of directories, for example
\((\"~/dev/app/\" \"~/dev/app-docs/\")).  The Project filter shows the
buffers of every project related to the current one."
  :type 'file
  :group 'tab-plus)

(defcustom tab-plus-desktop-save-views-only t
  "When non-nil, only save tab-tracked buffers that are in a saved view.
Buffers that were opened but never joined a view (and buffers in tear-off
views) are then left out of the desktop file."
  :type 'boolean
  :group 'tab-plus)
```

# Mode exclusions

## tab-plus--exclude-dape-modes
>Add every `dape-...-mode' major mode to `tab-line-exclude-modes'.

dape defines a handful of auxiliary major modes for its info/repl/memory
buffers (dape-repl-mode, dape-info-stack-mode, etc). Rather than hand
maintaining the list above as dape adds new ones, enumerate every
`dape-...-mode' major mode once dape is loaded and add any that are
missing.
```
(defun tab-plus--exclude-dape-modes ()
  "Add every `dape-...-mode' major mode to `tab-line-exclude-modes'."
  (when tab-plus-mode
    (dolist (mode (apropos-internal "\\`dape-.*-mode\\'"
                                    (lambda (s) (get s 'derived-mode-parent))))
      (unless (memq mode tab-line-exclude-modes)
        (push mode tab-line-exclude-modes)))
    (tab-plus--force-update t)))
```

# UI Styling

Unused: Some simple but readable close icons - use all-the-icons-insert to add a new one
```
(defconst tab-line-unused-close-icons '( "✖️" " "))
```

Override the height on the all the button so they are properly sized on 4k display
fixed in version 30

```
(defconst tab-plus-directory
  (file-name-directory (or load-file-name buffer-file-name)))
```

## tab-plus--dark-background-p
>Non-nil when the background of FACE is dark.

```
(defun tab-plus--dark-background-p (face)
  "Non-nil when the background of FACE is dark."
  (let ((rgb (color-values (let ((bg (face-background face nil t)))
			     (if (stringp bg) bg "white")))))
    (< (/ (apply #'+ rgb) 3.0) (/ 65535 2.0))))
```

## tab-plus--close-button
>Return the close button string using the icon matching the current theme.

```
(defun tab-plus--close-button ()
  "Return the close button string using the icon matching the current theme."
  (propertize " x "
	      'display `(image :type png
			       :file ,(expand-file-name
				       (if (tab-plus--dark-background-p 'tab-line-tab-current) "close-dark.png" "close.png")
				       tab-plus-directory)
			       :height (0.9 . em)
			       :face shadow
			       :margin (2 . 0)
			       :ascent center)
	      'keymap tab-line-tab-close-map
	      'mouse-face 'tab-line-close-highlight
	      'help-echo "Click to close tab"))
```

## tab-plus--update-close-button
>Set `tab-line-close-button' using the icon matching the current theme.

```
(defun tab-plus--update-close-button ()
  "Set `tab-line-close-button' using the icon matching the current theme."
  (setq tab-line-close-button (tab-plus--close-button)))
```

## tab-plus--left-button
>Return the `scroll-left' button string.

```
(defun tab-plus--left-button ()
  "Return the `scroll-left' button string."
  (propertize " <"
	      'display '(image :type xpm
			       :file "tabs/left-arrow.xpm" ;; builtin image
			       :height (0.8 . em)
			       :margin (2 . 0)
			       :ascent center)
	      'keymap tab-line-left-map
	      'mouse-face 'tab-line-highlight
	      'help-echo "Click to scroll left"))
```

## tab-plus--right-button
>Return the `scroll-right' button string.

```
(defun tab-plus--right-button ()
  "Return the `scroll-right' button string."
  (propertize "> "
	      'display '(image :type xpm
			       :file "tabs/right-arrow.xpm" ;; builtin image
			       :height (0.8 . em)
			       :margin (2 . 0)
			       :ascent center)
	      'keymap tab-line-right-map
	      'mouse-face 'tab-line-highlight
	      'help-echo "Click to scroll right"))
```

## tab-plus-register-buffer-name-function
>Register FUNCTION as the tab name transform for buffers in MODE.

Space the tabs out a bit
```
(defun tab-plus-register-buffer-name-function (mode function)
  "Register FUNCTION as the tab name transform for buffers in MODE."
  (setf (alist-get mode tab-plus-buffer-name-functions) function))
```

## tab-plus--space-tab-name
>Add display spaces around the tab name for BUFFER.

```
(defun tab-plus--space-tab-name (buffer &optional _buffers)
  "Add display spaces around the tab name for BUFFER."
  (let ((name (buffer-name buffer)))
    (when-let* ((fn (alist-get (buffer-local-value 'major-mode buffer)
                               tab-plus-buffer-name-functions)))
      (setq name (funcall fn name buffer)))
    (format " %s " name)))
```

# View Support

Structure for tracking the views
tab-plus concept of virtual views is a window configuration + buffer list
wstate is the printable `window-state-get' form, kept so layouts survive a desktop save.
```
(cl-defstruct tab-plus-view name buffers wc wstate)
```

Maintain a global list of views
TODO: we don't really need to capture the wc until a swap
defvar/unless so reloading this file doesn't discard the live views.
```
(defvar tab-plus-views (list (make-tab-plus-view :name "default" :wc (current-window-configuration))))
```
(setq tab-plus-current-view 0)

## tab-plus-get-current-view
>Return the current view.

```
(defun tab-plus-get-current-view ()
  "Return the current view."
  ;; Use the frame of the window being rendered, not the selected frame:
  ;; tab lines of unselected frames are redisplayed too.
  (let ((pos (frame-parameter (window-frame) 'tab-line-sel-view)))
    ;; During desktop-read the frame is restored with its saved index before
    ;; `tab-plus-views' is rebuilt, so the index can briefly be out of range.
    (or (nth (or pos 0) tab-plus-views) (car tab-plus-views))))
```

## tab-plus--save-view-state
>Save the current view state in memory.

Save any state - currently just the window configuration but I expect to add more.
```
(defun tab-plus--save-view-state ()
  "Save the current view state in memory."
  (let ((view (tab-plus-get-current-view)))
    (setf (tab-plus-view-wc view) (current-window-configuration)
          (tab-plus-view-wstate view) (window-state-get (frame-root-window) t))))
```

## tab-plus--get-buffer-list
>Return the list of all buffers in the current view.

Simple low-level accessor. Most callers should use tab-plus--get-filtered-buffer-list
```
(defun tab-plus--get-buffer-list ()
  "Return the list of all buffers in the current view."
  (tab-plus-view-buffers (tab-plus-get-current-view)))
```

## tab-plus--set-buffer-list
>Set the buffer list for the current view with FORM.

Simple setter
```
(defun tab-plus--set-buffer-list (form)
  "Set the buffer list for the current view with FORM."
  (setf (tab-plus-view-buffers (tab-plus-get-current-view)) form))
```

## tab-plus-reorder-buffers-by-usage
>Reorder the current view's buffers to match the most-recently-used order.

Reorder the current views buffer list to match the LRU order
in the native buffer-list
```
(defun tab-plus-reorder-buffers-by-usage ()
  "Reorder the current view's buffers to match the most-recently-used order."
  (interactive)
  (let* ((current-bufs (seq-filter 'tab-plus--buffer-filter (buffer-list)))
	 (intersect-tabs (seq-filter (lambda (it) (member it (tab-plus--get-buffer-list)))
				     current-bufs)))

    (tab-plus--set-buffer-list intersect-tabs)))
```

## tab-plus--get-view-by-name
>Retrieve the view by NAME.

Return the view with the given name
```
(defun tab-plus--get-view-by-name (name)
  "Retrieve the view by NAME."
  (seq-find (lambda (it) (equal (tab-plus-view-name it) name))   tab-plus-views))
```

## tab-plus-new-view
>Create a new view called NAME.

Create a new view and switch to it.
```
(defun tab-plus-new-view (name)
  "Create a new view called NAME."
  (interactive "sNew View name: ")
  (message "Creating view: %s" name)
  (when (tab-plus--get-view-by-name name)
    (error "View %s already exists" name))
  (setq tab-plus-views (append tab-plus-views (list (make-tab-plus-view :name name))))
  ;; Save the current wc
  (tab-plus--save-view-state)
  ;; Switch over
  (set-frame-parameter nil 'tab-line-sel-view (- (length tab-plus-views) 1))
  ;;  (setq tab-plus-current-view (- (length tab-plus-views) 1))
  ;; Switch to an initial scratch buffer
  (switch-to-buffer "*scratch*")
  (delete-other-windows)
  (force-mode-line-update))
```

## tab-plus--event-object-end
>Return the frame pixel (X . Y) right of the object clicked in EVENT.

```
(defun tab-plus--event-object-end (event)
  "Return the frame pixel (X . Y) right of the object clicked in EVENT."
  (let* ((posn (event-start event))
         (window (posn-window posn))
         (xy (posn-x-y posn))
         (edges (and (windowp window) (window-pixel-edges window))))
    (when (and edges (consp xy))
      (cons (+ (nth 0 edges)
               (- (car xy) (or (car-safe (posn-object-x-y posn)) 0))
               (or (car-safe (posn-object-width-height posn)) 0))
            (nth 1 edges)))))
```

## tab-plus-prompt-new-view
>Prompt for a new view name, beside the button clicked in mouse EVENT.

```
(defun tab-plus-prompt-new-view (&optional event)
  "Prompt for a new view name, beside the button clicked in mouse EVENT."
  (interactive (list (and (mouse-event-p last-input-event) last-input-event)))
  (let* ((end (and event (tab-plus--event-object-end event)))
         (name (tab-plus-quick-command
                "New view name: " end
                (and end (window-tab-line-height
                          (posn-window (event-start event)))))))
    (when name (tab-plus-new-view name))))

(defvar-keymap tab-plus-new-view-keymap
  "<tab-line> <mouse-1>" 'tab-plus-prompt-new-view
  "RET" #'tab-plus-new-view)

(defvar tab-plus-new-view-button
  (propertize " + "
	      'display '(image :type xpm
			       :file "tabs/new.xpm"
			       :height (0.8 . em)
			       :margin (2 . 0)
			       :ascent center)
	      'keymap tab-plus-new-view-keymap
	      'mouse-face 'tab-line-highlight
	      'help-echo "Click to add a view")
  "Propertized \"+\" button appended to the tab line to create a new view.")
```

## tab-plus-list-views
>Return a list of all the view names.

```
(defun tab-plus-list-views ()
  "Return a list of all the view names."
  (interactive)
  (mapcar 'tab-plus-view-name tab-plus-views))
```

## tab-plus-num-views
>Return the number of current views.

Number of views currently tracked
```
(defun tab-plus-num-views ()
  "Return the number of current views."
  (length tab-plus-views))
```

## tab-plus-switch-view-by-name
>Switch to a given view named NAME.

Switch between views
```
(defun tab-plus-switch-view-by-name (name)
  "Switch to a given view named NAME."
  (interactive (list (completing-read "Switch to view: " (tab-plus-list-views))))
  (let* ((new-view (tab-plus--get-view-by-name name))
	 (new-view-pos (cl-position new-view tab-plus-views))
	 (old-view (tab-plus-get-current-view)))

    (when (not new-view)
      (error "No view was found named %s" name))

    (when (and new-view (not (equal new-view old-view)))
      (progn
	(message "switch to %s" name)
	(tab-plus--save-view-state)
	(set-frame-parameter nil 'tab-line-sel-view new-view-pos)
	(cond ((tab-plus-view-wc new-view)
	       (set-window-configuration (tab-plus-view-wc new-view)))
	      ((tab-plus-view-wstate new-view)
	       (window-state-put (tab-plus-view-wstate new-view) (frame-root-window) 'safe)))))))
```

## tab-plus-close-view-by-name
>Close the view named NAME.

Close a view; the last remaining view can't be closed
```
(defun tab-plus-close-view-by-name (name)
  "Close the view named NAME."
  (interactive (list (completing-read "Close view: " (tab-plus-list-views))))
  (let* ((closing-view (tab-plus--get-view-by-name name))
	 (current-view (tab-plus-get-current-view)))
    (when (not closing-view)
      (error "No view was found named %s" name))

    (when (< (length tab-plus-views) 2)
      (error "You cannot close the last view"))

    (let* ((pos (cl-position closing-view tab-plus-views))
           (fallback (if (> pos 0) (1- pos) 0)))
      ;; switch to a neighbor if current is closing
      (when (equal closing-view current-view)
        (tab-plus-switch-view-by-name
         (tab-plus-view-name (nth (if (> pos 0) (1- pos) 1) tab-plus-views))))
      (tab-plus--remove-view closing-view fallback))))
```

## tab-plus--remove-view
>Remove VIEW and fix up the view index of every frame but EXCEPT-FRAME.
Frames that were showing VIEW get index FALLBACK (an index in the new list).

```
(defun tab-plus--remove-view (view fallback &optional except-frame)
  "Remove VIEW and fix up the view index of every frame but EXCEPT-FRAME.
Frames that were showing VIEW get index FALLBACK (an index in the new list)."
  (let ((pos (cl-position view tab-plus-views)))
    (setq tab-plus-views (delq view tab-plus-views))
    ;; Views are referenced by index, so fix up the frames.
    (dolist (f (frame-list))
      (unless (eq f except-frame)
        (let ((sel (frame-parameter f 'tab-line-sel-view)))
          (cond ((not (integerp sel)))
                ((= sel pos) (set-frame-parameter f 'tab-line-sel-view fallback))
                ((> sel pos) (set-frame-parameter f 'tab-line-sel-view (1- sel)))))))))
```

## tab-plus-rename-view
>Rename the view OLD-NAME to NEW-NAME.

```
(defun tab-plus-rename-view (old-name new-name)
  "Rename the view OLD-NAME to NEW-NAME."
  (interactive
   (let ((old (completing-read "Rename view: " (tab-plus-list-views) nil t
                               (tab-plus-view-name (tab-plus-get-current-view)))))
     (list old (read-string (format "Rename view %s to: " old) old))))
  (let ((view (or (tab-plus--get-view-by-name old-name)
                  (error "No view was found named %s" old-name))))
    (when (string-empty-p new-name)
      (error "A view name cannot be empty"))
    (unless (equal old-name new-name)
      (when (tab-plus--get-view-by-name new-name)
        (error "View %s already exists" new-name))
      (setf (tab-plus-view-name view) new-name)
      ;; A tear-off frame is tied to its view by name.
      (dolist (f (frame-list))
        (when (equal (frame-parameter f 'tab-plus-tear-off-view) old-name)
          (set-frame-parameter f 'tab-plus-tear-off-view new-name)
          (set-frame-parameter f 'name new-name)))
      (force-mode-line-update t)
      (tab-plus--force-update t))))
```

## tab-plus-next-view
>Switch to the new view in the list.

```
(defun tab-plus-next-view()
  "Switch to the new view in the list."
  (interactive)
  (let* ((oldpos (or (frame-parameter nil 'tab-line-sel-view) 0))
	 (newpos (mod (+ 1 oldpos) (length tab-plus-views)))
	 (new-view-name (tab-plus-view-name (nth newpos tab-plus-views))))

    ;;    (message "next %s to %s:%s" oldpos newpos  new-view-name)
    (tab-plus-switch-view-by-name  new-view-name)))
```

## tab-plus-prev-view
>Switch to the previous view in the list.

```
(defun tab-plus-prev-view()
  "Switch to the previous view in the list."
  (interactive)
  (let* ((oldpos (or (frame-parameter nil 'tab-line-sel-view) 0))
	 (newpos (mod (- oldpos 1) (length tab-plus-views)))
	 (new-view-name (tab-plus-view-name (nth newpos tab-plus-views))))

    ;;    (message "prev %s to %s:%s" oldpos newpos new-view-name)
    (tab-plus-switch-view-by-name  new-view-name)))
```

## tab-plus-switch-to-next-tab
>Switch to the next ARGth tab, or the first tab if none is selected.

```
(defun tab-plus-switch-to-next-tab (&optional arg)
  "Switch to the next ARGth tab, or the first tab if none is selected."
  (interactive "p")
  (let ((buffers (seq-keep (lambda (tab) (alist-get 'buffer tab))
                           (funcall tab-line-tabs-function))))
    (if (or (null buffers) (memq (current-buffer) buffers))
        (tab-line-switch-to-next-tab last-nonmenu-event (or arg 1))
      (switch-to-buffer (car buffers)))))
```

## tab-plus-switch-to-prev-tab
>Switch to the previous ARGth tab, or the last tab if none is selected.

```
(defun tab-plus-switch-to-prev-tab (&optional arg)
  "Switch to the previous ARGth tab, or the last tab if none is selected."
  (interactive "p")
  (let ((buffers (seq-keep (lambda (tab) (alist-get 'buffer tab))
                           (funcall tab-line-tabs-function))))
    (if (or (null buffers) (memq (current-buffer) buffers))
        (tab-line-switch-to-prev-tab last-nonmenu-event (or arg 1))
      (switch-to-buffer (car (last buffers))))))
```

## tab-plus--buffer-mode
>Returns the major mode associated with a BUFFER-OR-STRING.

categorize a buffer's mode
```
(defun tab-plus--buffer-mode(buffer-or-string)
  "Returns the major mode associated with a BUFFER-OR-STRING."
  (with-current-buffer buffer-or-string
    major-mode))
```

## tab-plus--buffer-filter
>Filter whether the given BUFFER is tracked.

```
(defun tab-plus--buffer-filter (buffer)
  "Filter whether the given BUFFER is tracked."
  (or (buffer-file-name buffer)
      (member (tab-plus--buffer-mode buffer) tab-plus-white-list-modes)
      (member (buffer-name buffer) tab-plus-white-list-buffer-names)))
```

## tab-plus--get-filtered-buffer-list
>Return the current filtered buffer list.

This filters out all special buffers and leaves only files and whitelisted buffers by mode
Also adds on the current buffer if it filters and isn't in the list
```
(defun tab-plus--get-filtered-buffer-list ()
  "Return the current filtered buffer list."
  (let* ((current-bufs (seq-filter 'tab-plus--buffer-filter (buffer-list)))
	 (intersect-tabs (seq-filter (lambda (it) (member it current-bufs)) (tab-plus--get-buffer-list)))
	 (new-tab (when (and (not (member (current-buffer) (tab-plus--get-buffer-list)))
			     (member (current-buffer) current-bufs))
		    (current-buffer))))
    (if new-tab
	(tab-plus--set-buffer-list (append intersect-tabs (list new-tab)))
      (tab-plus--set-buffer-list intersect-tabs))))
```

## tab-plus--skip-foreign-buffer
>Handle switching away from a WINDOW.
Prefer a BUFFER in the same view and group.

Window history (prev/next buffers, also restored from a saved window state) is shared by
every view, so killing/burying/cycling away from a buffer could land on one that belongs to
another view, and `tab-plus--get-filtered-buffer-list' would then adopt it into this one.
Likewise, prefer buffers in WINDOW's selected tab group so closing a tab stays in that group.
```
(defun tab-plus--skip-foreign-buffer (window buffer _bury-or-kill)
  "Handle switching away from a WINDOW.
Prefer a BUFFER in the same view and group."
  (with-selected-window window
    (let ((group (window-parameter window 'tab-line-group)))
      (if (tab-plus--buffer-filter buffer)
          (or (not (memq buffer (tab-plus--get-buffer-list)))
              (not (tab-plus--filter-buffers-by-group (list buffer) group)))
        ;; Untracked buffers have no tab, so they never belong to a selected group.
        (and group (not (equal group "All")))))))
```

## tab-plus--get-buffer-from-tab
>Get the buffer behind a TAB.

tabs may just be a buffer or an alist depending on the mode.
```
(defun tab-plus--get-buffer-from-tab (tab)
  "Get the buffer behind a TAB."
  (if (bufferp tab) tab (alist-get 'buffer tab)))
```

## tab-plus-shift-tab-right
>Shift current buffer or selected tab right after the EVENT.

Custom shift tab right tab-plus-shift-tab-right (&optional event)
```
(defun tab-plus-shift-tab-right (&optional event)
  "Shift current buffer or selected tab right after the EVENT."
  (interactive (list last-nonmenu-event))
  ;;  (when (tab-line-track-tap event)
  (let* ((posnp (and (listp event)
                     (event-start event)))
         (window (and posnp (posn-window posnp)))
         (tab (tab-line--get-tab-property 'tab (car (posn-string posnp))))
         (buffer (tab-plus--get-buffer-from-tab tab))
	 (n (seq-position (tab-plus--get-buffer-list) buffer)))
    (with-selected-window (or window (selected-window))

      (when (and n (< n (1- (length (tab-plus--get-buffer-list)))))
        (tab-plus--set-buffer-list
         (append
          (seq-take (tab-plus--get-buffer-list) n)
          (list (elt (tab-plus--get-buffer-list) (+ n 1)))
          (list (elt (tab-plus--get-buffer-list) n))
          (seq-drop (tab-plus--get-buffer-list) (+ n 2)))))))
  (force-mode-line-update))
```

## tab-plus-shift-tab-left
>Shift current buffer or selected tab left after the EVENT.

Custom tab shift left
```
(defun tab-plus-shift-tab-left (&optional event)
  "Shift current buffer or selected tab left after the EVENT."
  (interactive (list last-nonmenu-event))
  ;;  (when (tab-line-track-tap event)
  (let* ((posnp (and (listp event)
                     (event-start event)))
         (window (and posnp (posn-window posnp)))
         (tab (tab-line--get-tab-property 'tab (car (posn-string posnp))))
	 (buffer (tab-plus--get-buffer-from-tab tab))
	 (n (seq-position (tab-plus--get-buffer-list) buffer)))
    (with-selected-window (or window (selected-window))

      (when
          (and n (> n 0))
	(progn
          (tab-plus--set-buffer-list
           (append
            (seq-take (tab-plus--get-buffer-list) (- n 1))
            (list (elt (tab-plus--get-buffer-list) n))
            (list (elt (tab-plus--get-buffer-list) (- n 1)))
            (seq-drop (tab-plus--get-buffer-list) (+ n 1)))))))
    (force-mode-line-update)))
```

## tab-plus-copy-current-filename-to-clipboard
>Copy the current buffer name to the kill ring after EVENT.

```
(defun tab-plus-copy-current-filename-to-clipboard (&optional event)
  "Copy the current buffer name to the kill ring after EVENT."
  (interactive "e")
  (let* ((posnp (event-start event))
         (tab (get-pos-property 1 'tab (car (posn-string posnp))))
	 (buffer (tab-plus--get-buffer-from-tab tab))
	 (filename (and buffer (buffer-file-name buffer))))

    (if filename
	(kill-new filename)
      (message "No file associated with this tab"))))
```

## tab-plus--leave-window
>Stop showing BUFFER's tab in WINDOW without killing BUFFER.
Mirrors `tab-plus--close-tab': drop it from the view, switch away if WINDOW
shows it, and delete WINDOW if that was its only tab.

Like `tear-off-window' but acts on the clicked tab and also works when it
is the only window in the frame. The torn-off buffer gets its own view in
the new frame: views are global and shared by every frame on the same view,
so otherwise the new frame's tab line would re-add the buffer to the
original frame's tabs. The original window is then handled like
`tab-plus--close-tab' does, except the buffer is never killed.
```
(defun tab-plus--leave-window (buffer window)
  "Stop showing BUFFER's tab in WINDOW without killing BUFFER.
Mirrors `tab-plus--close-tab': drop it from the view, switch away if WINDOW
shows it, and delete WINDOW if that was its only tab."
  (with-selected-window window
    (let ((tab-list (tab-line-tabs-window-buffers)))
      (tab-plus--set-buffer-list (remove buffer (tab-plus--get-buffer-list)))
      (if (eq buffer (current-buffer))
          (bury-buffer)
        (set-window-prev-buffers window (assq-delete-all buffer (window-prev-buffers)))
        (set-window-next-buffers window (delq buffer (window-next-buffers))))
      (unless (cdr tab-list)
        (ignore-errors (delete-window window)))))
  ;; Redisplay hasn't run yet, so the window's tab group still belongs to the
  ;; torn-off buffer and would hide the buffer that took its place (e.g. a
  ;; non-file ghostel buffer while the group is still a file one).
  (when (window-live-p window)
    (with-selected-window window (tab-plus--auto-track-selected-window))))
```

## tab-plus--tear-off-buffer
>Move BUFFER, shown in WINDOW, into a new frame with its own view.

```
(defun tab-plus--tear-off-buffer (buffer window)
  "Move BUFFER, shown in WINDOW, into a new frame with its own view."
  (let* ((frame (make-frame))
         (n 1)
         (name (format "tear off[%d]" n)))
    (while (tab-plus--get-view-by-name name)
      (setq n (1+ n)
            name (format "tear off[%d]" n)))
    (setq tab-plus-views (append tab-plus-views
				 (list (make-tab-plus-view :name name
							   :buffers (list buffer)))))
    (with-selected-frame frame
      (set-frame-parameter nil 'tab-line-sel-view (1- (length tab-plus-views)))
      (set-frame-parameter nil 'tab-plus-tear-off-view name)
      (switch-to-buffer buffer))
    (tab-plus--leave-window buffer window)
    (force-mode-line-update t)
    (tab-plus--force-update t)
    (select-frame-set-input-focus frame)
    (redisplay t)
    frame))
```

## tab-plus--close-tear-off-view
>Close the view created by tearing off a tab into FRAME, if any.

Only the view name is kept on the frame: frame parameters are written to the
desktop file, which can't hold a view's buffers.
```
(defun tab-plus--close-tear-off-view (frame)
  "Close the view created by tearing off a tab into FRAME, if any."
  (when-let* ((name (frame-parameter frame 'tab-plus-tear-off-view))
              (view (tab-plus--get-view-by-name name))
              (pos (cl-position view tab-plus-views)))
    (tab-plus--remove-view view 0 frame)))
```


## tab-plus-tear-off-tab
>Move the buffer of the tab clicked in event E into a new frame.

```
(defun tab-plus-tear-off-tab (&optional e)
  "Move the buffer of the tab clicked in event E into a new frame."
  (interactive "e")
  (let* ((posnp (event-start e))
         (window (posn-window posnp))
         (tab (get-pos-property 1 'tab (car (posn-string posnp))))
         (buffer (tab-plus--get-buffer-from-tab tab)))
    (when buffer
      (tab-plus--tear-off-buffer buffer window))))
```

## tab-plus-tear-off-view
>Show the view NAME in a new frame, in the filter group of WINDOW.
The new frame is named NAME.  If the selected frame was showing that view it
switches to the previous view (or the next one, for the first view).

Unlike a tear-off tab, the view is not removed when the new frame closes.
```
(defun tab-plus-tear-off-view (name &optional window)
  "Show the view NAME in a new frame, in the filter group of WINDOW.
The new frame is named NAME.  If the selected frame was showing that view it
switches to the previous view (or the next one, for the first view)."
  (interactive (list (completing-read "Tear off view: " (tab-plus-list-views) nil t)))
  (let* ((view (or (tab-plus--get-view-by-name name)
                   (error "No view was found named %s" name)))
         (pos (cl-position view tab-plus-views))
         (window (if (window-live-p window) window (selected-window)))
         (orig-frame (window-frame window))
         (group (window-parameter window 'tab-line-group)))
    (when (< (length tab-plus-views) 2)
      (user-error "Cannot tear off the only view"))
    (with-selected-frame orig-frame
      (when (eq view (tab-plus-get-current-view))
        (tab-plus-switch-view-by-name
         (tab-plus-view-name (nth (if (> pos 0) (1- pos) 1) tab-plus-views)))))
    (let ((frame (make-frame `((name . ,name)))))
      (with-selected-frame frame
        (set-frame-parameter nil 'tab-line-sel-view pos)
        (cond ((tab-plus-view-wstate view)
               (window-state-put (tab-plus-view-wstate view) (frame-root-window) 'safe))
              ((tab-plus-view-buffers view)
               (switch-to-buffer (car (tab-plus-view-buffers view)))))
        (dolist (w (window-list frame 'no-minibuf))
          (set-window-parameter w 'tab-line-group group)
          (set-window-parameter w 'tab-line-hscroll nil)))
      (force-mode-line-update t)
      (tab-plus--force-update t)
      (select-frame-set-input-focus frame)
      (redisplay t)
      frame)))
```

## tab-plus--tab-context-menu
>Pop up the context menu for a tab-line tab.
EVENT is the click event that triggers this menu.

Override original definition of tab-line-tab-context-menu
Bind custom actions into the context menu if we are not in group mode
```
(defun tab-plus--tab-context-menu (&optional event)
  "Pop up the context menu for a tab-line tab.
EVENT is the click event that triggers this menu."
  (interactive "e")

  ;; The views row is entered from the groups row, so `tab-line-groups' is still set here;
  ;; `tab-plus--get-tabs' gives views precedence and so do we.
  (when (window-parameter nil 'tab-line-views)
    (let* ((posnp (event-start event))
           (window (posn-window posnp))
           (tab (get-pos-property 1 'tab (car (posn-string posnp))))
           (name (alist-get 'view tab))
           (menu (make-sparse-keymap (propertize "Context Menu" 'hide t))))
      (when name
        (define-key-after menu [renameview]
          (list 'menu-item "Rename View"
                (lambda () (interactive)
                  (let ((new (read-string (format "Rename view %s to: " name) name)))
                    (tab-plus-rename-view name new)))
                :help "Rename this view"))
        (when (> (tab-plus-num-views) 1)
          (define-key-after menu [tearoffview]
            (list 'menu-item "Tear Off View"
                  (lambda () (interactive) (tab-plus-tear-off-view name window))
                  :help "Show this view in a new frame")))
        (popup-menu menu))))

  (unless (or (window-parameter nil 'tab-line-groups)
	      (window-parameter nil 'tab-line-views))
    (let ((menu (make-sparse-keymap (propertize "Context Menu" 'hide t))))
      (define-key-after menu [close]
	'(menu-item "Close" tab-line-close-tab :help "Close the tab"))
      (define-key-after menu [shiftleft]
	'(menu-item "Shift Left" tab-plus-shift-tab-left :help "Shift the tab left"))
      (define-key-after menu [shiftright]
	'(menu-item "Shift Right" tab-plus-shift-tab-right :help "Shift the tab right"))
      (define-key-after menu [tearoff]
	'(menu-item "Tear Off Window" tab-plus-tear-off-tab :help "Move this tab into a new frame"))
      (define-key-after menu [copypath]
	'(menu-item "Copy Path" tab-plus-copy-current-filename-to-clipboard :help "Copy the current tab filename to the clipboard"))
      (define-key-after menu [reorder-lru]
	'(menu-item "Reorder tabs by usage" tab-plus-reorder-buffers-by-usage :help "Reorder the tabs based on their usage in the buffer-list"))

      (popup-menu menu))))
```

## tab-plus--buffer-in-multiple-views-p
>Predicate that tests if a BUFFER belongs to multiple views.

```
(defun tab-plus--buffer-in-multiple-views-p (buffer)
  "Predicate that tests if a BUFFER belongs to multiple views."
  (let ((count 0))
    (dolist (view tab-plus-views)
      (when (member buffer (tab-plus-view-buffers view)) (setq count (+ 1 count))))

    (> count 1)))
```


## tab-plus--close-tab
>Close a tab after an EVENT.

Logic to carefully close a tab. buffer is only killed if its the last one.
```
(defun tab-plus--close-tab (&optional event)
  "Close a tab after an EVENT."
  (let* ((posnp (event-start event))
         (window (posn-window posnp))
         (tab (get-pos-property 1 'tab (car (posn-string posnp))))
	 (buffer (tab-plus--get-buffer-from-tab tab)))

    (if (tab-plus--buffer-in-multiple-views-p buffer)
	;; The buffer is in other views so only:
	;; remove this buffer from the buffer list for this view and switch
	(let* ((view (tab-plus-get-current-view))
	       (new-buffers (remove buffer (tab-plus-view-buffers view))))

	  (setf (tab-plus-view-buffers view) new-buffers)

	  (if new-buffers (switch-to-buffer (nth 0 new-buffers))
	    (switch-to-buffer "*scratch*")))

      ;; This buffer is only in this view
      (with-selected-window window
	;; Only a window actually displaying BUFFER keeps it alive,
	(let ((tab-list (tab-line-tabs-window-buffers))
              (shown-elsewhere (seq-some (lambda (w) (not (eq w window)))
                                         (get-buffer-window-list buffer nil t))))
          (if shown-elsewhere
              (progn
		(if (eq buffer (current-buffer))
                    (bury-buffer)
                  (set-window-prev-buffers window (assq-delete-all buffer (window-prev-buffers)))
                  (set-window-next-buffers window (delq buffer (window-next-buffers))))
		(unless (cdr tab-list)
                  (ignore-errors (delete-window window))))
	    (progn
              (and (kill-buffer buffer)
                   (unless (cdr tab-list)
                     (ignore-errors (delete-window window))))))))
      )))
```

## tab-plus--close-tab-advice
>Close the selected tab.
If the tab is presented in another window, close it by using `bury-buffer'.
If the tab is unique to all existing windows, kill the buffer with
`kill-buffer'.  Lastly, if no tabs are left in the window, it is deleted with
`delete-window'. E supplies the trigger event.

```
(defun tab-plus--close-tab-advice (&optional e)
  "Close the selected tab.
If the tab is presented in another window, close it by using `bury-buffer'.
If the tab is unique to all existing windows, kill the buffer with
`kill-buffer'.  Lastly, if no tabs are left in the window, it is deleted with
`delete-window'. E supplies the trigger event."
  (interactive "e")

  (let* ((posnp (event-start e))
	 (tab (get-pos-property 1 'tab (car (posn-string posnp))))
	 (close (unless (bufferp tab) (alist-get 'close tab))))

    ;; User the specified close function if specified or default to tab-plus--close-tab
    (if (functionp close) (funcall close e) (tab-plus--close-tab e))
    (force-mode-line-update)))
```

# Drag and drop support

## tab-plus--pointer-outside-frame
>Return the pointer's absolute (X . Y) if it is outside FRAME, else nil.

```
(defun tab-plus--pointer-outside-frame (frame)
  "Return the pointer's absolute (X . Y) if it is outside FRAME, else nil."
  (when-let* ((pos (mouse-absolute-pixel-position))
              (edges (frame-edges frame 'outer-edges)))
    (pcase-let ((`(,left ,top ,right ,bottom) edges))
      (unless (and (>= (car pos) left) (< (car pos) right)
                   (>= (cdr pos) top) (< (cdr pos) bottom))
        pos))))
```

## tab-plus--window-at-pointer
>Return the window under pointer POS in a frame other than EXCLUDE-FRAME.
POS is an absolute (X . Y) pixel position.  Only visible frames count.  Falls
back to that frame's selected window when the pointer is over frame chrome
rather than a window.

```
(defun tab-plus--window-at-pointer (pos exclude-frame)
  "Return the window under pointer POS in a frame other than EXCLUDE-FRAME.
POS is an absolute (X . Y) pixel position.  Only visible frames count.  Falls
back to that frame's selected window when the pointer is over frame chrome
rather than a window."
  (cl-some
   (lambda (f)
     (when (and (not (eq f exclude-frame)) (frame-visible-p f) (not (frame-parent f))
                (null (tab-plus--pointer-outside-frame f)))
       (or (seq-find (lambda (w)
                       (pcase-let ((`(,l ,top ,r ,b) (window-absolute-pixel-edges w)))
                         (and (>= (car pos) l) (< (car pos) r)
                              (>= (cdr pos) top) (< (cdr pos) b)
                              (not (window-dedicated-p w))
                              (not (window-parameter w 'window-side)))))
                     (window-list f 'no-minibuf))
           (frame-selected-window f))))
   (frame-list)))
```

## tab-plus--move-buffer-to-window
>Move BUFFER's tab from FROM-WINDOW's frame into TO-WINDOW's frame.
A tear-off frame left without tabs is deleted.

```
(defun tab-plus--move-buffer-to-window (buffer from-window to-window)
  "Move BUFFER's tab from FROM-WINDOW's frame into TO-WINDOW's frame.
A tear-off frame left without tabs is deleted."
  (let ((from-frame (window-frame from-window))
        (to-frame (window-frame to-window)))
    (with-selected-window to-window
      (unless (memq buffer (tab-plus--get-buffer-list))
        (tab-plus--set-buffer-list (append (tab-plus--get-buffer-list) (list buffer))))
      (switch-to-buffer buffer))
    (tab-plus--leave-window buffer from-window)
    (when-let* (((frame-live-p from-frame))
                (name (frame-parameter from-frame 'tab-plus-tear-off-view))
                (view (tab-plus--get-view-by-name name))
                ((not (seq-some #'buffer-live-p (tab-plus-view-buffers view)))))
      (delete-frame from-frame))
    (tab-plus--force-update t)
    (select-frame-set-input-focus to-frame)))
```

## tab-plus-mouse-move-tab
>Move a tab to a different position on the tab line after an EVENT.
This command should be bound to a drag event.  It moves the tab
at the mouse-down event to the position at mouse-up event.

todo may need to force update more expansively for multiple windows when split
```
(defun tab-plus-mouse-move-tab (event)
  "Move a tab to a different position on the tab line after an EVENT.
This command should be bound to a drag event.  It moves the tab
at the mouse-down event to the position at mouse-up event."
  (interactive "e")
  (let* ((from-str (car (posn-string (event-start event))))
         (to-str (car (posn-string (event-end event))))
         (from-rowcol (posn-col-row (event-start event)))
         (to-rowcol (posn-col-row (event-end event)))
         (from (and from-str (tab-line--get-tab-property 'tab from-str)))
         (to (and to-str (tab-line--get-tab-property 'tab to-str)))
         (from-buffer (tab-plus--get-buffer-from-tab from))
         (to-buffer (tab-plus--get-buffer-from-tab to))
         (window (posn-window (event-start event)))
         (outside-pos (and from-buffer (window-live-p window)
                           (tab-plus--pointer-outside-frame (window-frame window)))))

    ;;    (message "move %s p:%s to %s p:%s" from-str (car from-rowcol) to-str (car to-rowcol))

    (cond
     ;; Released outside the frame: tear the tab off into a frame at the pointer.
     ;; Released over another frame: move the tab into that frame's window.
     (outside-pos
      (if-let* ((target (tab-plus--window-at-pointer outside-pos (window-frame window))))
          (tab-plus--move-buffer-to-window from-buffer window target)
        (let ((frame (tab-plus--tear-off-buffer from-buffer window)))
          (set-frame-position frame (car outside-pos) (cdr outside-pos)))))

     ;; Only adjust when the drag started and ended on two distinct real tabs.
     ;; A drop that lands off the tab strip (blank fill area, scroll/filter
     ;; buttons, or just off the strip) has to-str/to as nil; without this
     ;; guard the dragged buffer got removed from the list below but never
     ;; re-inserted (nothing matches a nil to-buffer), so it silently vanished.
     ;; if going left to right add on the right and vice versa if going right to left
     ((and from-buffer to-buffer (not (eq from-buffer to-buffer)))
      (tab-plus--set-buffer-list
       (reverse (let (value)
                  (dolist (elt (tab-plus--get-buffer-list) value)
                    ;; add the element in its new position moving leftwards
                    (if (and (equal elt to-buffer) (> (car from-rowcol) (car to-rowcol)))
                        (setq value (cons from-buffer value)))
                    ;; add all other elements in old position
                    (if (not (equal elt from-buffer))
                        (setq value (cons elt value)))
                    ;; add the element in its new position moving rightwards
                    (if (and (equal elt to-buffer) (>= (car to-rowcol) (car from-rowcol)))
                        (setq value (cons from-buffer value)))))))
      (force-mode-line-update))

     ;; Dropped on blank tab-line space in the same window (right of the last
     ;; tab): move the tab to the end.  Buttons have a string but no tab, so
     ;; they are excluded by the null to-str check.
     ((and from-buffer (null to-str)
           (eq (posn-area (event-end event)) 'tab-line)
           (eq (posn-window (event-end event)) window)
           (memq from-buffer (tab-plus--get-buffer-list)))
      (tab-plus--set-buffer-list
       (append (delq from-buffer (copy-sequence (tab-plus--get-buffer-list)))
               (list from-buffer)))
      (force-mode-line-update)))))
```

# Git State Management

Git state is gathered by an asynchronous `git status' per buffer.  The tab-line
render only reads the cache (and starts a refresh when it is stale), so it never
blocks on git.  When a refresh finishes with a changed state the sentinel asks
for a redisplay of the tab lines.
```
(defvar-local tab-plus-git-state-cache nil
  "Cons of (STATE . TIMESTAMP) from the last `tab-plus--git-state' check.
STATE is `edited', `needs-merge', `up-to-date' or nil (untracked, ignored,
								    not in a repository, or git failed).")

(defvar-local tab-plus--git-process nil
  "The in-flight `git status' process for this buffer, if any.")

(defconst tab-plus-git-state-cache-ttl 120
  "Seconds a cached result from `tab-plus--git-state' is considered fresh.")

(defconst tab-plus--git-conflict-codes '("DD" "AU" "UD" "UA" "DU" "AA" "UU")
  "Two-letter `git status --porcelain' codes for unmerged paths.")
```

## tab-plus--parse-git-status
>Return the git state described by the porcelain `git status' OUTPUT.

```
(defun tab-plus--parse-git-status (output)
  "Return the git state described by the porcelain `git status' OUTPUT."
  (let ((line (car (split-string output "\n" t))))
    (if (null line)
	'up-to-date
      (let ((code (substring line 0 (min 2 (length line)))))
	(cond ((member code tab-plus--git-conflict-codes) 'needs-merge)
	      ((member code '("??" "!!")) nil)
	      (t 'edited))))))
```

## tab-plus--git-sentinel
>Record the result of the finished git status PROC for BUFFER and redraw.

```
(defun tab-plus--git-sentinel (proc buffer)
  "Record the result of the finished git status PROC for BUFFER and redraw."
  (unless (process-live-p proc)
    (let* ((pbuf (process-buffer proc))
	   (state (and (buffer-live-p pbuf)
		       (eq (process-status proc) 'exit)
		       (zerop (process-exit-status proc))
		       (tab-plus--parse-git-status
			(with-current-buffer pbuf (buffer-string))))))
      (when (buffer-live-p pbuf) (kill-buffer pbuf))
      ;; A superseded process (killed on save) must not clobber the newer result.
      (when (and (buffer-live-p buffer)
		 (eq (buffer-local-value 'tab-plus--git-process buffer) proc))
	(with-current-buffer buffer
	  (let ((old (car tab-plus-git-state-cache)))
	    (setq tab-plus--git-process nil
		  tab-plus-git-state-cache (cons state (float-time)))
	    (unless (eq old state)
	      (force-mode-line-update t))))))))
```

## tab-plus--git-refresh
>Start an asynchronous git status check for the file visited by BUFFER.

```
(defun tab-plus--git-refresh (buffer)
  "Start an asynchronous git status check for the file visited by BUFFER."
  (with-current-buffer buffer
    (unless (process-live-p tab-plus--git-process)
      (let ((file (buffer-file-name buffer)))
	;; A deleted directory makes the process spawn signal; that must not abort the tab-line.
	(condition-case nil
	    (let ((default-directory (file-name-directory file)))
	      (if (not (file-directory-p default-directory))
		  (setq tab-plus-git-state-cache (cons nil (float-time)))
		(setq tab-plus--git-process
		      (make-process
		       :name "tab-plus-git"
		       :buffer (generate-new-buffer " *tab-plus-git*" t)
		       :command (list "git" "--no-optional-locks" "status" "--porcelain=v1"
				      "--" (file-local-name file))
		       :connection-type 'pipe
		       :noquery t
		       :file-handler t
		       :sentinel (lambda (proc _event)
				   (tab-plus--git-sentinel proc buffer))))))
	  (error (setq tab-plus-git-state-cache (cons nil (float-time)))))))))
```

## tab-plus--git-state
>Return the cached git state of BUFFER.
A stale cache is refreshed in the background.

```
(defun tab-plus--git-state (buffer)
  "Return the cached git state of BUFFER.
A stale cache is refreshed in the background."
  (with-current-buffer buffer
    (when (or (null tab-plus-git-state-cache)
	      (>= (- (float-time) (cdr tab-plus-git-state-cache))
		  tab-plus-git-state-cache-ttl))
      (tab-plus--git-refresh buffer))
    (car tab-plus-git-state-cache)))
```

## tab-plus--git-refresh-after-save
>Re-check the git state of the saved buffer, dropping any check already running.

```
(defun tab-plus--git-refresh-after-save ()
  "Re-check the git state of the saved buffer, dropping any check already running."
  (when buffer-file-name
    (when (process-live-p tab-plus--git-process)
      (delete-process tab-plus--git-process))
    (setq tab-plus--git-process nil)
    (tab-plus--git-refresh (current-buffer))))
```

## tab-plus--git-marker
>Return MARKER propertized on FACE, in COLOR when SELECTED-P and gray otherwise.

```
(defun tab-plus--git-marker (marker face selected-p color)
  "Return MARKER propertized on FACE, in COLOR when SELECTED-P and gray otherwise."
  (propertize (format "%s " marker) 'face
	      `(:inherit ,face :foreground ,(if selected-p color "gray50") :height .9 :slant normal)))
```

# Group and Tab Selection

## tab-plus--add-view-button
>Append the new-view button to the tab-line FORMAT in the views view.

Advice to add on add-new view button in the view view
```
(defun tab-plus--add-view-button (format)
  "Append the new-view button to the tab-line FORMAT in the views view."
  (if (window-parameter nil 'tab-line-views)
      (append format (list tab-plus-new-view-button))
    format))
```

Only show the tab-line on the active window. The `tab-line-format' window
parameter overrides the buffer-local value; `none' removes the line entirely.
```
(defvar tab-plus--quick-command-active nil
  "Non-nil while the quick command frame is open.")
```

## tab-plus--update-tab-line-visibility
>Hide the tab-line on every window of FRAME except the active one.

```
(defun tab-plus--update-tab-line-visibility (&optional frame)
  "Hide the tab-line on every window of FRAME except the active one."
  (unless tab-plus--quick-command-active
    (let* ((frame (or frame (selected-frame)))
           (active (if (minibuffer-window-active-p (minibuffer-window frame))
                       (minibuffer-selected-window)
                     (frame-selected-window frame))))
      (dolist (win (window-list frame 'never))
        (set-window-parameter win 'tab-line-format (if (eq win active) nil 'none))))))
```

## tab-plus--format-tab
>Override for `tab-line-tab-name-format-function' for TAB.
Adds a modified-buffer face and indicator to TAB.
 TABS contains the whole set of tabs.

Custom tab-line-name-format function to add on a face for the modified signifier
so it can be colored or not depending on being selected
and filter icon to the first tab
```
(defun tab-plus--format-tab (tab tabs)
  "Override for `tab-line-tab-name-format-function' for TAB.
Adds a modified-buffer face and indicator to TAB.
  TABS contains the whole set of tabs."
  (let* ((buffer (tab-plus--get-buffer-from-tab tab))
         (selected-p (if buffer
                         (eq buffer (window-buffer))
                       (cdr (assq 'selected tab))))

         (name (if buffer
                   (funcall tab-line-tab-name-function buffer tabs)
                 (cdr (assq 'name tab))))
         (face (if selected-p
                   'tab-line-tab-current
                 'tab-line-tab-inactive)))

    ;; the face funcs are called even when the tab isn't a buffer
    ;; so we can't use buffer directly here
    (dolist (fn tab-line-tab-face-functions)
      (progn
	(setf face (funcall fn tab tabs face (bufferp tab) selected-p))))

    (apply 'propertize
           (concat
	    ;; Append FACE rather than replace so an icon's own :family face survives.
	    (let ((str (string-replace "%" "%%" name))) ;; (bug#57848)
	      (add-face-text-property 0 (length str) face t str)
	      (add-text-properties 0 (length str)
	                           `(keymap ,tab-line-tab-map
					    help-echo ,(if selected-p "Current tab"
							 "Click to select tab")
					    ;; Don't turn mouse-1 into mouse-2 (bug#49247)
					    follow-link ignore)
	                           str)
	      str)

	    ;; Modified marker - TODO - move to custom faces
	    (cond ((and buffer (buffer-modified-p buffer) (buffer-file-name buffer))
		   (if selected-p
		       (propertize (format "%s " tab-plus-modified-marker) 'face `(:inherit ,face :foreground "red2" :height .9 :slant normal ))
		     (propertize (format "%s " tab-plus-modified-marker) 'face `(:inherit ,face :foreground "gray50" :height .9 :slant normal ))))

		  ((and buffer (buffer-file-name buffer)
			(pcase (tab-plus--git-state buffer)
			  ('edited (tab-plus--git-marker tab-plus-git-modified-marker face selected-p "dark cyan"))
			  ('needs-merge (tab-plus--git-marker tab-plus-git-needs-merge-marker face selected-p "dark orange"))))))

            (let* ((close (or (and (or buffer (assq 'close tab))
                                   tab-line-close-button-show
                                   (not (eq tab-line-close-button-show
                                            (if selected-p 'non-selected
                                              'selected)))
                                   tab-line-close-button)
                              ""))
                   (close2 (copy-sequence close)))

              ;; Don't overwrite the icon face
              (add-face-text-property 0 (length close2) face t close2)
              close2))

           `(
             tab ,tab
             ,@(if selected-p '(selected t))
             mouse-face tab-line-highlight))
    ))
```


## tab-plus-select-group
>Select the current GROUP to filter by.

```
(defun tab-plus-select-group (group)
  "Select the current GROUP to filter by."
  (interactive
   (let* ((buffers (funcall tab-line-tabs-buffer-list-function))
	  (groups (delq nil (mapcar #'car (seq-group-by #'tab-line-tabs-buffer-group-name
							buffers)))))
     (list
      (completing-read
       "Filter: "
       (append
	(when (tab-plus-buffer-project-root (current-buffer)) '("Project"))
	'("Files" "All")
	(when (tab-plus--find-first #'tab-plus--buffer-modified-file-p buffers) '("Modified"))
	groups)
       nil nil nil))))

  (let ((name (substring-no-properties group)))
    (set-window-parameter nil 'tab-line-groups nil)
    (set-window-parameter nil 'tab-line-group name)
    (set-window-parameter nil 'tab-line-hscroll nil)
    ;; We have to switch buffers if the selected group doesn't match
    ;; Otherwise `tab-plus--auto-track-selected-window' snaps the group back
    ;; to the current buffer's group.
    (let ((candidates (tab-plus--filter-buffers-by-group
		       (funcall tab-line-tabs-buffer-list-function) name)))
      (when (and candidates (not (memq (current-buffer) candidates)))
	(let ((switch-to-buffer-obey-display-actions nil))
	  (switch-to-buffer (car candidates)))))))
```

## tab-plus--make-group-tab
>Setup a tabgroup named GROUPNAME for SELECTED-GROUP.
This formats the built tab structure for a group.

Group of tab constructors
```
(defun tab-plus--make-group-tab (selected-group groupname)
  "Setup a tabgroup named GROUPNAME for SELECTED-GROUP.
This formats the built tab structure for a group."

  (let ((formatted-name   (format " %s " groupname)))
    `(tab
      (name . ,formatted-name)
      (selected . ,(equal selected-group groupname))
      (select . ,(lambda ()
		   (tab-plus-select-group groupname))))))
```

## tab-plus--make-view-category-tab
>Make a view tab named VIEWNAME for the SELECTED-VIEW.

```
(defun tab-plus--make-view-category-tab (selected-view viewname)
  "Make a view tab named VIEWNAME for the SELECTED-VIEW."
  (let ((formatted-name   (format " %s " viewname)))
    `(tab
      (name . ,formatted-name)
      (selected . ,(equal selected-view viewname))
      (select . ,(lambda ()
                   (set-window-parameter nil 'tab-line-views t)
                   (set-window-parameter nil 'tab-line-hscroll nil))))))
```

## tab-plus--make-view-tab
>Make a tab for VIEWNAME for the SELECTED-VIEW.

```
(defun tab-plus--make-view-tab (selected-view viewname)
  "Make a tab for VIEWNAME for the SELECTED-VIEW."
  (let* ((formatted-name (format " %s " viewname))
	 (new-view (tab-plus--get-view-by-name viewname))
	 (new-view-pos (cl-position new-view tab-plus-views)))
    `(tab
      (name . ,formatted-name)
      (view . ,viewname)
      (selected . ,(equal selected-view viewname))
      ,@(when (> (length tab-plus-views) 1)
          `((close . ,(lambda (&optional _buffer)
                        (tab-plus-close-view-by-name viewname)))))
      (select . ,(lambda ()
                   (tab-plus-switch-view-by-name viewname)
                   (set-frame-parameter nil 'tab-line-sel-view new-view-pos)
                   (set-window-parameter nil 'tab-line-hscroll nil))))))
```


## tab-plus--buffer-modified-file-p
>Predicate for whether a tab is for a modified BUFFER.

predicate to determine if a buffer is modified and backed by a file
```
(defun tab-plus--buffer-modified-file-p (buffer)
  "Predicate for whether a tab is for a modified BUFFER."
  (and (buffer-file-name buffer) (buffer-modified-p buffer)))
```

Per-buffer cache of project membership: (PATH ROOTS . MEMBERP).  Membership is
recomputed only when the buffer's path or the current set of related roots changes,
instead of rescanning every buffer (as `project-buffers' does) on each redraw.
```
(defvar-local tab-plus-project-membership-cache nil)
```

## tab-plus--normalize-root
>Return ROOT as an absolute directory name with a trailing slash, or nil.

```
(defun tab-plus--normalize-root (root)
  "Return ROOT as an absolute directory name with a trailing slash, or nil."
  (when root (expand-file-name (file-name-as-directory root))))

(defvar tab-plus--related-projects-cache nil
  "Cache of (FILE MTIME . GROUPS) for `tab-plus--related-roots'.")
```

## tab-plus--related-project-groups
>Return the normalized related-project groups, re-reading the file if it changed.

```
(defun tab-plus--related-project-groups ()
  "Return the normalized related-project groups, re-reading the file if it changed."
  (let* ((file tab-plus-related-projects-file)
         (mtime (and file (file-attribute-modification-time (file-attributes file))))
         (cache tab-plus--related-projects-cache))
    (if (and cache (equal (car cache) file) (equal (cadr cache) mtime))
        (cddr cache)
      (let ((groups (when mtime
                      (condition-case nil
                          (with-temp-buffer
                            (insert-file-contents file)
                            (mapcar (lambda (g) (delq nil (mapcar #'tab-plus--normalize-root g)))
                                    (read (current-buffer))))
                        (error nil)))))
        (setq tab-plus--related-projects-cache (cons file (cons mtime groups)))
        groups))))
```

## tab-plus--related-roots
>Return ROOT followed by every project root related to it.
ROOT must already be normalized with `tab-plus--normalize-root'.

```
(defun tab-plus--related-roots (root)
  "Return ROOT followed by every project root related to it.
ROOT must already be normalized with `tab-plus--normalize-root'."
  (let ((roots (list root)))
    (dolist (group (tab-plus--related-project-groups))
      (when (member root group)
        (dolist (r group) (cl-pushnew r roots :test #'equal))))
    (nreverse roots)))
```

## tab-plus-relate-projects
>Tie the project ROOTS together in `tab-plus-related-projects-file'.
Every existing group containing any of ROOTS is merged with ROOTS into one
group; all other groups are left alone.

```
(defun tab-plus-relate-projects (roots)
  "Tie the project ROOTS together in `tab-plus-related-projects-file'.
Every existing group containing any of ROOTS is merged with ROOTS into one
group; all other groups are left alone."
  (interactive
   (list (completing-read-multiple "Relate projects (comma separated): "
                                   (project-known-project-roots) nil nil)))
  (let ((new (delete-dups (delq nil (mapcar #'tab-plus--normalize-root roots))))
        (merged nil)
        (rest nil))
    (when (< (length new) 2)
      (user-error "Need at least two projects to relate"))
    (setq merged new)
    (dolist (group (tab-plus--related-project-groups))
      (if (seq-some (lambda (r) (member r new)) group)
          (dolist (r group) (cl-pushnew r merged :test #'equal))
        (push group rest)))
    (with-temp-file tab-plus-related-projects-file
      (let ((print-length nil) (print-level nil))
        (pp (append (nreverse rest) (list merged)) (current-buffer))))
    (setq tab-plus--related-projects-cache nil)
    (message "Related projects: %s"
             (mapconcat (lambda (r) (file-name-nondirectory (directory-file-name r)))
                        merged ", "))))
```

## tab-plus--buffer-in-project-p
>Return non-nil if BUFFER belongs to the project rooted at ROOT or a related one.
ROOT must already be normalized with `tab-plus--normalize-root'.

```
(defun tab-plus--buffer-in-project-p (buffer root)
  "Return non-nil if BUFFER belongs to the project rooted at ROOT or a related one.
ROOT must already be normalized with `tab-plus--normalize-root'."
  (when root
    (let ((roots (tab-plus--related-roots root)))
      ;; A pinned project (e.g. a terminal's) wins over its (cd-able) directory.
      (if-let* ((pinned (buffer-local-value 'tab-plus-pinned-project buffer)))
          (and (member (tab-plus--normalize-root pinned) roots) t)
        (let ((path (or (buffer-file-name buffer)
		        (buffer-local-value 'default-directory buffer)))
              (cache (buffer-local-value 'tab-plus-project-membership-cache buffer)))
          (if (and cache (equal (car cache) path) (equal (cadr cache) roots))
              (cddr cache)
            (let ((member (and path (seq-some (lambda (r) (file-in-directory-p path r)) roots) t)))
              (with-current-buffer buffer
	        (setq tab-plus-project-membership-cache (cons path (cons roots member))))
              member)))))))
```

## tab-plus-repin-buffer
>Repin a buffer to a specific project.
ROOT should be a project root.

```
(defun tab-plus-repin-buffer (root)
  "Repin a buffer to a specific project.
ROOT should be a project root."
  (interactive
   (list
    (completing-read "Project: " (project-known-project-roots) nil nil
                     nil 'file-name-history)))
  (setq-local tab-plus-pinned-project (expand-file-name root)))
```

## tab-plus--filter-buffers-by-group
>Filter the list of BUFFERS for ones in the CURGROUP.

Filter the list of buffers based on the selected group
if Files then return all of the file based buffers.
if Project then return all buffers in the curent project.
```
(defun  tab-plus--filter-buffers-by-group (buffers curgroup)
  "Filter the list of BUFFERS for ones in the CURGROUP."
  (cond ((or (not curgroup) (equal curgroup "All")) buffers)
        ((equal curgroup "Files")
         (seq-filter (lambda (b) (buffer-file-name b)) buffers))

        ((equal curgroup "Project")
         (let ((root (tab-plus-buffer-project-root (current-buffer))))
           (seq-filter (lambda (b) (tab-plus--buffer-in-project-p b root)) buffers)))

        ((equal curgroup "Modified")
         (seq-filter (lambda (b) (tab-plus--buffer-modified-file-p b)) buffers))

        (t (seq-filter (lambda (b)
                         (equal (tab-line-tabs-buffer-group-name b) curgroup))
		       buffers))))
```

## tab-plus--find-first
>Find the first match from FILTER on the LIST.

```
(defun tab-plus--find-first (filter list)
  "Find the first match from FILTER on the LIST."
  (cond ((null list) nil)
        ((funcall filter (car list)) (car list))
        (t (tab-plus--find-first filter (cdr list)))))
```

## tab-plus--get-tabs
>Return a list of tabs that should be displayed in the tab line.
This version is based on tab-line-tabs-buffers-groups but changes first
 group to an icon and adds on all files

Setup the list of tabs to be displayed.
Note: these will returned in the tab list format
tab-plus--format-tab is then responsible for formatting each one i.e faces / close icons etc.
```
(defun tab-plus--get-tabs ()
  "Return a list of tabs that should be displayed in the tab line.
This version is based on tab-line-tabs-buffers-groups but changes first
  group to an icon and adds on all files"

  (cond
   ;; views view
   ((window-parameter nil 'tab-line-views)
    (let* ((selected-view (tab-plus-view-name (tab-plus-get-current-view)))
	   (tabs (mapcar (lambda (view)
			   (tab-plus--make-view-tab selected-view (tab-plus-view-name view)))
			 tab-plus-views)))
      tabs))

   ;; groups view
   ((window-parameter nil 'tab-line-groups)
    (let* ((buffers (funcall tab-line-tabs-buffer-list-function))
	   (groups (delq nil (mapcar #'car (seq-group-by
					    (lambda (buffer)
					      (tab-line-tabs-buffer-group-name
					       buffer))
                                            buffers))))
	   (selected-group (window-parameter nil 'tab-line-group))
	   (tabs (mapcar (apply-partially 'tab-plus--make-group-tab selected-group) groups)))

      ;;insert a Files and Project group
      (append
       (when (tab-plus-buffer-project-root (current-buffer))
	 (list (tab-plus--make-group-tab selected-group "Project")))
       (list (tab-plus--make-group-tab selected-group "Files"))
       (list (tab-plus--make-group-tab selected-group "All"))

       ;; Insert a modified group if any files are modified
       (when (tab-plus--find-first 'tab-plus--buffer-modified-file-p buffers)
	 (list (tab-plus--make-group-tab selected-group "Modified")))
       tabs
       (list (tab-plus--make-view-category-tab
	      (tab-plus-view-name (tab-plus-get-current-view)) "Views")))))

   ;; default tabs view
   (t (let* (
	     (selected-group (window-parameter nil 'tab-line-group))
	     (all-buffers (funcall tab-line-tabs-buffer-list-function))
	     (buffers (tab-plus--filter-buffers-by-group all-buffers selected-group))
	     (sorted-buffers (if (functionp tab-line-tabs-buffer-group-sort-function)
				 (seq-sort tab-line-tabs-buffer-group-sort-function
					   buffers)
			       buffers))
	     (tabs (mapcar (lambda (buffer)
			     `(tab
			       (name . ,(funcall tab-line-tab-name-function buffer))
			       (selected . ,(eq buffer (current-buffer)))
			       (buffer . ,buffer)
			       (close . tab-plus--close-tab)))
			   sorted-buffers)))

	;;	(message "chk g:%s b:%s" selected-group buffers)
	tabs))))
```

## tab-plus--auto-track-selected-window
>Switch the tab group to match the current window.

If the current window is in a valid group that is not currently
set - switch the selected group to match it.
TODO: make configurable?
```
(defun tab-plus--auto-track-selected-window (&optional _frame)
  "Switch the tab group to match the current window."
  (let ((bufgroup (tab-line-tabs-buffer-group-name (current-buffer)))
	(filep (buffer-file-name (current-buffer)))
	(valid (tab-plus--buffer-filter (current-buffer)))
	(selected-group (window-parameter nil 'tab-line-group)))

    ;;    (message "autotrack: %s %s %s %s" bufgroup filep valid selected-group)

    (when (or (and (not selected-group) valid)
	      (and selected-group
		   valid
		   (not (equal selected-group "All"))
		   (not (equal bufgroup selected-group))
		   ;; Optimization: lets files skip the project buffer list rebuild below.
		   (not (and filep (equal selected-group "Project") (project-current nil)))
		   (not (and (equal selected-group "Project")
			     (tab-plus--filter-buffers-by-group (list (current-buffer)) "Project")))
		   (not (and filep (equal selected-group "Files")))))

      (set-window-parameter nil 'tab-line-group bufgroup))))
```


# Serialization
```
(cl-defstruct tab-plus-persist-view name buffernames wstate)
```

## tab-plus--tear-off-view-names
>Return all the tear off window view names.

```
(defun tab-plus--tear-off-view-names ()
  "Return all the tear off window view names."
  (delq nil (mapcar (lambda (f) (frame-parameter f 'tab-plus-tear-off-view)) (frame-list))))
```

## tab-plus--convert-to-persist-format
>Serialize VIEW for persistence to the desktop.

serialize a view
```
(defun tab-plus--convert-to-persist-format (view)
  "Serialize VIEW for persistence to the desktop."
  (make-tab-plus-persist-view
   :name (tab-plus-view-name view)
   :buffernames (mapcar #'buffer-name (seq-filter #'buffer-live-p (tab-plus-view-buffers view)))
   :wstate (tab-plus-view-wstate view)))
```

## tab-plus--serialize-views
>Serialize all of the views.

serialize all views except tear-off ones, which belong to frames that aren't restored
```
(defun tab-plus--serialize-views ()
  "Serialize all of the views."
  (let ((skip (tab-plus--tear-off-view-names)))
    (mapcar #'tab-plus--convert-to-persist-format
            (seq-remove (lambda (v) (member (tab-plus-view-name v) skip)) tab-plus-views))))
```

## tab-plus--convert-from-persist-format
>Deserialize the desktop and create a new tab for VIEW.

Deserialize a view, dropping buffers that desktop didn't recreate
```
(defun tab-plus--convert-from-persist-format (view)
  "Deserialize the desktop and create a new tab for VIEW."
  (make-tab-plus-view :name (tab-plus-persist-view-name view)
		      :buffers (delq nil (mapcar #'get-buffer (tab-plus-persist-view-buffernames view)))
		      :wstate (tab-plus-persist-view-wstate view)))
```

## tab-plus--deserialize-views
>Deserialize all the VIEWS from the desktop file.

```
(defun tab-plus--deserialize-views (views)
  "Deserialize all the VIEWS from the desktop file."
  (mapcar #'tab-plus--convert-from-persist-format views))
```

## tab-plus--save-to-frame
>Save all view data in the current frame prior to desktop save.

```
(defun tab-plus--save-to-frame ()
  "Save all view data in the current frame prior to desktop save."
  (tab-plus--save-view-state)
  (set-frame-parameter nil 'tab-plus-views (tab-plus--serialize-views))
  (set-frame-parameter nil 'tab-plus-sel-view-name
		       (let ((name (tab-plus-view-name (tab-plus-get-current-view))))
                         (unless (member name (tab-plus--tear-off-view-names)) name))))
```

## tab-plus--rebuild-buffer-list-from-frame-params
>Process the saved views in the frame parameters and set up live frame to match.

```
(defun tab-plus--rebuild-buffer-list-from-frame-params ()
  "Process the saved views in the frame parameters and set up live frame to match."
  (let* ((views (tab-plus--deserialize-views (frame-parameter nil 'tab-plus-views)))
         (sel (frame-parameter nil 'tab-plus-sel-view-name)))
    (when views
      (setq tab-plus-views views)
      (set-frame-parameter nil 'tab-line-sel-view
                           (or (cl-position sel views :key #'tab-plus-view-name :test #'equal) 0)))
    (force-mode-line-update)))
```

## tab-plus--desktop-save-buffer-p
>Around advice for `desktop-save-buffer-p' honoring views-only saving.
ORIG is the original function, FILENAME is the file being saved,
 BUFNAME is the buffer, MODE is the mode, REST is all remaining arguments.

This runs after `desktop-save-hook', so the view lists are already current.
```
(defun tab-plus--desktop-save-buffer-p (orig filename bufname mode &rest rest)
  "Around advice for `desktop-save-buffer-p' honoring views-only saving.
ORIG is the original function, FILENAME is the file being saved,
  BUFNAME is the buffer, MODE is the mode, REST is all remaining arguments."
  (let ((buffer (get-buffer bufname))
        (skip (tab-plus--tear-off-view-names)))
    (and (apply orig filename bufname mode rest)
         (or (not tab-plus-desktop-save-views-only)
             (not buffer)
             (not (tab-plus--buffer-filter buffer))
             (seq-some (lambda (v)
                         (and (not (member (tab-plus-view-name v) skip))
			      (memq buffer (tab-plus-view-buffers v))))
		       tab-plus-views)))))
```

Preserve the directory where the script was loaded from for
use in doing relative open of resource files
```
(defvar tab-plus-load-dir (file-name-directory load-file-name)
  "Directory `tab-plus' was loaded from, used to locate icon resources.")

(defvar-keymap tab-plus-filter-button-map
  :doc "Local keymap for `tab-line-mode' filter button."
  "<tab-line> <mouse-1>" #'tab-plus-select-filter-button
  "RET" #'tab-plus-select-filter-button)
```

## tab-plus--filter-help-echo
>Return help text for the filter button, naming the project in Project mode.

```
(defun tab-plus--filter-help-echo ()
  "Return help text for the filter button, naming the project in Project mode."
  (let* ((group (window-parameter nil 'tab-line-group))
         (root (and (equal group "Project")
                    (tab-plus-buffer-project-root (current-buffer))))
         (name (and root (file-name-nondirectory (directory-file-name root)))))
    (format "Click to change tab filtering\nCurrent filter: %s"
            (cond (name (format "Project (%s)" name))
                  (group group)
                  (t "All")))))
```

## tab-plus--add-on-filter-button
>Add on filter button at the front of the TABS list via advice.

```
(defun tab-plus--add-on-filter-button (tabs)
  "Add on filter button at the front of the TABS list via advice."
  (let* ((group-view (window-parameter nil 'tab-line-groups))
	 (viewp (window-parameter nil 'tab-line-views))
	 (icon-file (cond (viewp "desktop2.png")
			  ((tab-plus--dark-background-p 'tab-line) "funnel4-dark.png")
			  (t "funnel4.png")))
	 (icon-color (modus-themes-get-color-value 'bg-tab-bar t))
	 (icon-name (format "%s%s" tab-plus-load-dir icon-file)))

    ;; Only prepend the filter button when in buffer-groups mode
    (if (eq  tab-line-tabs-function 'tab-plus--get-tabs)
	(cons
	 (propertize "▼"
		     'face `(:box (:line-width (0 . 4) :color ,icon-color ))
		     'keymap tab-plus-filter-button-map
		     'help-echo (tab-plus--filter-help-echo)
		     'follow-link 'ignore
		     'display `(image :type png
				      :file ,icon-name
				      :height (0.8 . em)
				      :margin (3 . 0)
				      :relief ,(if group-view -3 3)
				      :ascent 97
				      ))
	 tabs)
      tabs)))
```

## tab-plus--on-theme-change
>Update the current tabline.

Update the current tabline. Used as a theme load hook.
```
(defun tab-plus--on-theme-change (_theme)
  "Update the current tabline."
  (tab-plus--update-close-button)
  (tab-plus--force-update nil))
```

## tab-plus-select-filter-button
>Handle an EVENT for the tab filter button.

keymap action for when the filter button is selected
Swaps between group and file mode
```
(defun tab-plus-select-filter-button (&optional _event)
  "Handle an EVENT for the tab filter button."
  (interactive "e")
  (let ((group-view (window-parameter nil 'tab-line-groups)))
    (if group-view
	(progn
	  ;; turn off group and view view
	  (set-window-parameter nil 'tab-line-groups nil)
	  (set-window-parameter nil 'tab-line-views nil)
          (set-window-parameter nil 'tab-line-hscroll nil))
      (progn
	;; turn on group view
	(set-window-parameter nil 'tab-line-groups t)
        (set-window-parameter nil 'tab-line-hscroll nil))))

  (force-mode-line-update))
```

Note: the tab-plus-aware modeline segments themselves (the eglot/flymake
counter and the current tab-plus view) are defined in modeline.el, alongside
the rest of the modeline segment code, and included there unconditionally.

Input is read in a one-line, minibuffer-only child frame placed beside the
clicked button, so the normal minibuffer provides all the editing keys.
Input row: a minibuffer-only child frame beside the clicked button.
```
(defface quick-command-face '((t :inherit highlight))
  "Face for the quick command input field.")

(defface quick-command-prompt-face '((t :inherit bold))
  "Face for the quick command prompt (inverse of the default by default).")

(defconst tab-plus--quick-command-frame-params
  '((minibuffer . only) (name . "quick-command") (visibility . nil)
    (undecorated . t) (no-other-frame . t)
    (internal-border-width . 0) (child-frame-border-width . 0)
    (left-fringe . 0) (right-fringe . 0)
    (right-divider-width . 0) (bottom-divider-width . 0)
    (vertical-scroll-bars) (horizontal-scroll-bars))
  "Frame parameters that strip the quick command frame down to one line.")
```

## tab-plus--quick-command-style
>Show the prompt as an inverse chip, then a gap in the tab-line colors.

```
(defun tab-plus--quick-command-style ()
  "Show the prompt as an inverse chip, then a gap in the tab-line colors."
  (let ((parent (or (frame-parent) (selected-frame)))
        (end (minibuffer-prompt-end)))
    (face-remap-add-relative
     'minibuffer-prompt 'quick-command-prompt-face
     (list :foreground (face-background 'default parent)
           :background (face-foreground 'default parent)))
    (when (eq (char-before end) ?\s)
      (let ((inhibit-read-only t))
        (put-text-property
         (1- end) end 'face
         (list :foreground (face-foreground 'tab-line nil 'default)
               :background (face-background 'tab-line nil 'default)))))))
```

## tab-plus--quick-command-read
>Read a string with PROMPT, in the quick command style if STYLED.
Return nil if the input is empty or aborted.

```
(defun tab-plus--quick-command-read (prompt &optional styled)
  "Read a string with PROMPT, in the quick command style if STYLED.
Return nil if the input is empty or aborted."
  (let* ((minibuffer-setup-hook
          (append minibuffer-setup-hook
                  (and styled '(tab-plus--quick-command-style))))
         (input (condition-case nil (read-string prompt) (quit nil))))
    (and input (not (string-empty-p input)) input)))
```

## tab-plus--quick-command-make-frame
>Make a hidden input frame in PARENT, WIDTH wide, centered in a ROW-high row.
Its left edge is at X and its row starts at Y.  It uses the `tab-line' font.

```
(defun tab-plus--quick-command-make-frame (parent x y width row)
  "Make a hidden input frame in PARENT, WIDTH wide, centered in a ROW-high row.
Its left edge is at X and its row starts at Y.  It uses the `tab-line' font."
  (let ((window-min-height 1)
        (window-min-width 1)
        (frame-resize-pixelwise t)
        (height (face-attribute 'tab-line :height parent t)))
    (let ((frame (make-frame
                  `((parent-frame . ,parent)
                    (foreground-color . ,(face-foreground 'quick-command-face nil t))
                    (background-color . ,(face-background 'quick-command-face nil t))
                    ,@tab-plus--quick-command-frame-params))))
      (set-face-attribute
       'default frame
       :family (face-attribute 'tab-line :family parent t)
       :height (if (floatp height)
                   (round (* height (face-attribute 'default :height parent)))
                 height))
      (let ((line (min row (frame-char-height frame))))
        (set-frame-size frame width line t)
        (set-frame-position frame x (+ y (/ (- row line) 2))))
      frame)))
```

## tab-plus-quick-command
>Read a string with PROMPT in a child frame beside POSITION; nil if empty.
POSITION is a frame pixel (X . Y), by default below the tab-line.  The input
is centered in a row HEIGHT pixels high.  Before Emacs 31, use the minibuffer.

```
(defun tab-plus-quick-command (&optional prompt position height)
  "Read a string with PROMPT in a child frame beside POSITION; nil if empty.
POSITION is a frame pixel (X . Y), by default below the tab-line.  The input
is centered in a row HEIGHT pixels high.  Before Emacs 31, use the minibuffer."
  (let ((prompt (or prompt "Quick command: ")))
    (if (< emacs-major-version 31)
        (tab-plus--quick-command-read prompt)
      (let* ((parent (selected-frame))
             (edges (window-pixel-edges))
             (pos (or position (cons (nth 0 edges)
                                     (+ (nth 1 edges) (window-tab-line-height)))))
             (char-width (frame-char-width parent))
             (room (- (frame-pixel-width parent) (car pos)))
             (cramped (< room (* 20 char-width)))
             (width (if cramped (* 30 char-width) (min (* 40 char-width) room)))
             (row (or height (frame-char-height parent)))
             (frame (tab-plus--quick-command-make-frame
                     parent
                     (max 0 (min (car pos) (- (frame-pixel-width parent) width)))
                     (+ (cdr pos) (if cramped row 0))
                     width row)))
        (unwind-protect
            (let ((tab-plus--quick-command-active t))
              (make-frame-visible frame)
              (select-frame-set-input-focus frame)
              (tab-plus--quick-command-read prompt t))
          (delete-frame frame)
          (select-frame-set-input-focus parent)
          (tab-plus--update-tab-line-visibility parent))))))
```

# Debugging

## tab-plus-buffer-project-root
>Return the project root BUFFER belongs to, or nil.
A terminal's pinned `tab-plus-pinned-project' wins over its directory.

```
(defun tab-plus-buffer-project-root (buffer)
  "Return the project root BUFFER belongs to, or nil.
A terminal's pinned `tab-plus-pinned-project' wins over its directory."
  (or (tab-plus--normalize-root (buffer-local-value 'tab-plus-pinned-project buffer))
      (with-current-buffer buffer
        (when-let* ((pr (project-current nil)))
          (tab-plus--normalize-root (project-root pr))))))
```

## tab-plus--buffer-groups
>Return the list of tab group names BUFFER is assigned to.
ROOT is the project root used for the virtual "Project" group.

```
(defun tab-plus--buffer-groups (buffer root)
  "Return the list of tab group names BUFFER is assigned to.
ROOT is the project root used for the virtual \"Project\" group."
  (seq-filter (lambda (g) (and g (not (equal g ""))))
	      (list (when (buffer-file-name buffer) "Files")
                    (when (and root (tab-plus--buffer-in-project-p buffer root)) "Project")
                    (when (tab-plus--buffer-modified-file-p buffer) "Modified")
                    (tab-line-tabs-buffer-group-name buffer))))
```

## tab-plus--window-mode
>Describe which kind of tab line WINDOW is showing.

```
(defun tab-plus--window-mode (window)
  "Describe which kind of tab line WINDOW is showing."
  (cond ((window-parameter window 'tab-line-views) "views")
        ((window-parameter window 'tab-line-groups) "groups")
        (t "tabs")))
```

## tab-plus-dump-state
>Show all tab-plus state in the *tab-plus-state* buffer.
Lists frames, windows, views and every tracked buffer with the groups it is
 assigned to and its project root.

```
(defun tab-plus-dump-state ()
  "Show all tab-plus state in the *tab-plus-state* buffer.
Lists frames, windows, views and every tracked buffer with the groups it is
  assigned to and its project root."
  (interactive)
  (let ((buf (get-buffer-create "*tab-plus-state*"))
        (frames (frame-list))
        (views tab-plus-views)
        (origin (selected-window)))
    (with-current-buffer buf
      (let ((inhibit-read-only t))
        (special-mode)
        (erase-buffer)
        (insert (format "== Frames (%d) ==\n" (length frames)))
        (dolist (f frames)
          (let* ((sel (frame-parameter f 'tab-line-sel-view))
                 (view (nth (or sel 0) views)))
            (insert (format "%s%s: view %s (index %s)%s\n"
                            (if (eq f (selected-frame)) "* " "  ")
                            (frame-parameter f 'name)
                            (if view (format "%S" (tab-plus-view-name view)) "<none>")
                            sel
                            (if-let* ((tear (frame-parameter f 'tab-plus-tear-off-view)))
                                (format " [tear-off %S]" tear) "")))
            (dolist (w (window-list f 'no-minibuf))
	      (let* ((wbuf (window-buffer w))
                     (group (window-parameter w 'tab-line-group))
                     (root (tab-plus-buffer-project-root wbuf)))
                (insert (format "    %s%s  buffer=%s  mode=%s  group=%s  project=%s\n"
                                (if (eq w origin) "* " "  ")
                                w (buffer-name wbuf) (tab-plus--window-mode w)
                                (if group (format "%S" group) "nil")
                                (or root "-")))
                (when view
                  (insert (format "      shown tabs: %s\n"
                                  (mapconcat #'buffer-name
                                             (tab-plus--filter-buffers-by-group
					      (seq-filter #'buffer-live-p (tab-plus-view-buffers view))
					      group)
                                             ", "))))))))
        (insert (format "\n== Views (%d) ==\n" (length views)))
        (dolist (view views)
          (let ((bufs (tab-plus-view-buffers view)))
            (insert (format "\n[%s]  %d buffer(s)%s\n"
                            (tab-plus-view-name view) (length bufs)
                            (if (tab-plus-view-wstate view) "  (window state saved)" "")))
            (dolist (b bufs)
	      (if (not (buffer-live-p b))
                  (insert "  <dead buffer>\n")
                (let ((root (tab-plus-buffer-project-root b)))
                  (insert (format "  %-32s groups=%s  tracked=%s\n"
                                  (buffer-name b)
                                  (mapconcat #'identity (tab-plus--buffer-groups b root) ",")
                                  (if (tab-plus--buffer-filter b) "yes" "no")))
                  (insert (format "    mode=%s  file=%s\n    project=%s%s\n"
                                  (tab-plus--buffer-mode b)
                                  (or (buffer-file-name b) "-")
                                  (or root "-")
                                  (if (buffer-local-value 'tab-plus-pinned-project b) " (pinned)" ""))))))))
        (let ((untracked (seq-filter
                          (lambda (b)
                            (and (tab-plus--buffer-filter b)
                                 (not (seq-some (lambda (v) (memq b (tab-plus-view-buffers v))) views))))
                          (buffer-list))))
          (insert (format "\n== Trackable buffers in no view (%d) ==\n" (length untracked)))
          (dolist (b untracked)
            (insert (format "  %s\n" (buffer-name b)))))
        (goto-char (point-min))))
    (pop-to-buffer buf)))
```

# Minor mode

```
(defconst tab-plus--drag-key "<tab-line> <drag-mouse-1>"
  "Key in `tab-line-tab-map' bound to `tab-plus-mouse-move-tab'.")

(defconst tab-plus--hooks
  '((delete-frame-functions . tab-plus--close-tear-off-view)
    (window-selection-change-functions . tab-plus--update-tab-line-visibility)
    (window-configuration-change-hook . tab-plus--update-tab-line-visibility)
    (window-buffer-change-functions . tab-plus--auto-track-selected-window)
    (desktop-after-read-hook . tab-plus--rebuild-buffer-list-from-frame-params)
    (desktop-save-hook . tab-plus--save-to-frame)
    (after-save-hook . tab-plus--git-refresh-after-save)
    (enable-theme-functions . tab-plus--on-theme-change))
  "Alist of (HOOK . FUNCTION) installed by `tab-plus-mode'.")

(defconst tab-plus--advice
  '((tab-line-tab-context-menu :override tab-plus--tab-context-menu)
    (tab-line-close-tab :override tab-plus--close-tab-advice)
    (tab-line-format :filter-return tab-plus--add-view-button)
    (tab-line-format-template :filter-return tab-plus--add-on-filter-button)
    (desktop-save-buffer-p :around tab-plus--desktop-save-buffer-p))
  "List of (SYMBOL HOW FUNCTION) advice installed by `tab-plus-mode'.")

(defvar tab-plus--saved-settings nil
  "Alist of (VARIABLE . VALUE) replaced by `tab-plus-mode', restored on disable.")

(defvar tab-plus--saved-drag-binding nil
  "One-element list holding the prior binding of `tab-plus--drag-key', if saved.")

(defvar tab-plus--saved-global-tab-line-mode nil
  "One-element list holding the prior state of `global-tab-line-mode', if saved.")
```

## tab-plus--settings
>Return the alist of (VARIABLE . VALUE) that `tab-plus-mode' installs.

```
(defun tab-plus--settings ()
  "Return the alist of (VARIABLE . VALUE) that `tab-plus-mode' installs."
  `((tab-line-exclude-modes . ,(copy-sequence tab-plus-exclude-modes))
    ;; Always suppress the tab line separator in both windows and term mode
    (tab-line-separator . " ")
    (tab-line-close-button . ,(tab-plus--close-button))
    (tab-line-left-button . ,(tab-plus--left-button))
    (tab-line-right-button . ,(tab-plus--right-button))
    (tab-line-tab-name-function . tab-plus--space-tab-name)
    ;; only put a close button on selected tabs - set to nil if totally unwanted
    (tab-line-close-button-show . selected)
    (switch-to-prev-buffer-skip . tab-plus--skip-foreign-buffer)
    (tab-line-tab-name-format-function . tab-plus--format-tab)
    ;; Use custom tab grouping function.
    (tab-line-tabs-function . tab-plus--get-tabs)
    ;; Preserve manual tab ordering (drag-and-drop, shift left/right via the
    ;; context menu). Stock tab-line defaults this to an alphabetical sort,
    ;; which silently re-sorted the buffer list back into place on every
    ;; redisplay -- right after a reorder took effect -- making drag-and-drop
    ;; and the context-menu shift commands look like they did nothing.
    (tab-line-tabs-buffer-group-sort-function . nil)
    ;; Same list function as the one overridden in basic mode
    (tab-line-tabs-buffer-list-function . tab-plus--get-filtered-buffer-list)
    ;; Make each window's selected filter group survive `window-state-get'/desktop save.
    (window-persistent-parameters
     . ,(cons '(tab-line-group . writable)
              (assq-delete-all 'tab-line-group (copy-sequence window-persistent-parameters))))))
```

## -enable
>Install the `tab-plus-mode' settings, hooks, advice and key binding.

```
(defun -enable ()
  "Install the `tab-plus-mode' settings, hooks, advice and key binding."
  (unless tab-plus--saved-global-tab-line-mode
    (setq tab-plus--saved-global-tab-line-mode (list global-tab-line-mode)))
  (pcase-dolist (`(,var . ,value) (tab-plus--settings))
    (unless (assq var tab-plus--saved-settings)
      (push (cons var (symbol-value var)) tab-plus--saved-settings))
    (set var value))
  (unless tab-plus--saved-drag-binding
    (setq tab-plus--saved-drag-binding
          (list (keymap-lookup tab-line-tab-map tab-plus--drag-key nil t))))
  (keymap-set tab-line-tab-map tab-plus--drag-key #'tab-plus-mouse-move-tab)
  (pcase-dolist (`(,hook . ,fn) tab-plus--hooks)
    (add-hook hook fn))
  (pcase-dolist (`(,symbol ,how ,fn) tab-plus--advice)
    (advice-add symbol how fn))
  (unless (frame-parameter nil 'tab-line-sel-view)
    (set-frame-parameter nil 'tab-line-sel-view 0))
  (global-tab-line-mode 1)
  (if (featurep 'dape)
      (tab-plus--exclude-dape-modes)
    (eval-after-load 'dape #'tab-plus--exclude-dape-modes))
  (tab-plus--update-tab-line-visibility))
```

## -disable
>Undo everything `tab-plus--enable' installed.

```
(defun -disable ()
  "Undo everything `tab-plus--enable' installed."
  (pcase-dolist (`(,symbol ,_how ,fn) tab-plus--advice)
    (advice-remove symbol fn))
  (pcase-dolist (`(,hook . ,fn) tab-plus--hooks)
    (remove-hook hook fn))
  (when tab-plus--saved-drag-binding
    (if-let* ((old (car tab-plus--saved-drag-binding)))
        (keymap-set tab-line-tab-map tab-plus--drag-key old)
      (keymap-unset tab-line-tab-map tab-plus--drag-key t))
    (setq tab-plus--saved-drag-binding nil))
  (pcase-dolist (`(,var . ,value) tab-plus--saved-settings)
    (set var value))
  (setq tab-plus--saved-settings nil)
  (dolist (frame (frame-list))
    (dolist (win (window-list frame 'never))
      (when (eq (window-parameter win 'tab-line-format) 'none)
        (set-window-parameter win 'tab-line-format nil))))
  (when (and tab-plus--saved-global-tab-line-mode
             (not (car tab-plus--saved-global-tab-line-mode)))
    (global-tab-line-mode -1))
  (setq tab-plus--saved-global-tab-line-mode nil)
  (tab-plus--force-update t))
```

####autoload
```
(define-minor-mode tab-plus-mode
  "Toggle browser-style tabs and views built on `tab-line'.
When enabled, install the tab-plus tab line settings, hooks, advice and
  mouse binding, and turn on `global-tab-line-mode'.  Disabling restores the
  previous values."
  :global t
  :group 'tab-plus
  (if tab-plus-mode (-enable) (-disable)))

(provide 'tab-plus)
```

read-symbol-shorthands: (("-" . "tab-plus--"))
# tab-plus.el ends here

> This file was auto-generated by elispdoc.el
