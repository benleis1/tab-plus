;; -*- lexical-binding: t; -*-
;; ERT tests for the pure/deterministic pieces of tab-plus.el: the
;; view list bookkeeping (`tab-plus-views'), the generic `tab-plus--find-first'
;; helper, the buffer/group filtering predicates, and the
;; persist-format round trip. Anything that renders an actual tab
;; line, moves real windows around, or depends on `vc'/project state
;; (`tab-plus--get-tabs', `tab-plus--format-tab', the mouse-drag commands, ...)
;; is out of scope here.
(require 'ert)
(require 'cl-lib)
(require 'tab-line)

;; In the normal CI flow (see .github/workflows/test.yml) `init.el' is
;; loaded first, which loads `tab-plus.el' itself -- so the
;; functions under test are already defined by the time this file
;; loads. This fallback just makes the file independently runnable too
;; (e.g. `emacs -Q --batch -l ert -l tab-plus-tests.el -f
;; ert-run-tests-batch-and-exit'), since `tab-plus.el' has no
;; `provide' of its own to key a `require' off of.
(unless (fboundp 'tab-plus--find-first)
  (load (expand-file-name "tab-plus.el"
                          (file-name-directory
                           (or load-file-name buffer-file-name default-directory)))))

;; `tab-plus-views'/the frame's `tab-line-sel-view' parameter are global
;; state that the real tab line reads and mutates continuously --
;; every test below runs against a throwaway view list instead of the
;; live one, restoring both afterwards so it can't bleed into other
;; tests (in either direction).
(defmacro tab-plus-tests--with-view-list (views start-pos &rest body)
  "Run BODY with `tab-plus-views' bound to VIEWS and the selected frame's
`tab-line-sel-view' parameter set to START-POS, restoring both
afterwards."
  (declare (indent 2))
  `(let ((tab-plus-tests--old-views tab-plus-views)
         (tab-plus-tests--old-sel (frame-parameter nil 'tab-line-sel-view)))
     (unwind-protect
         (progn
           (setq tab-plus-views ,views)
           (set-frame-parameter nil 'tab-line-sel-view ,start-pos)
           ,@body)
       (setq tab-plus-views tab-plus-tests--old-views)
       (set-frame-parameter nil 'tab-line-sel-view tab-plus-tests--old-sel))))

;;; `tab-plus--find-first'

(ert-deftest tab-plus-test/find-first-returns-first-match ()
  (should (equal (tab-plus--find-first (lambda (x) (> x 2)) '(1 2 3 4)) 3)))

(ert-deftest tab-plus-test/find-first-nil-when-no-match ()
  (should (null (tab-plus--find-first (lambda (x) (> x 10)) '(1 2 3)))))

(ert-deftest tab-plus-test/find-first-nil-on-empty-list ()
  (should (null (tab-plus--find-first #'identity nil))))

;;; View list bookkeeping: `tab-plus--get-view-by-name', `tab-plus-list-views',
;;; `tab-plus-num-views'

(ert-deftest tab-plus-test/get-view-by-name-finds-match ()
  (tab-plus-tests--with-view-list
   (list (make-tab-plus-view :name "default") (make-tab-plus-view :name "work")) 0
   (should (equal (tab-plus-view-name (tab-plus--get-view-by-name "work")) "work"))))

(ert-deftest tab-plus-test/get-view-by-name-nil-when-absent ()
  (tab-plus-tests--with-view-list (list (make-tab-plus-view :name "default")) 0
				    (should (null (tab-plus--get-view-by-name "nope")))))

(ert-deftest tab-plus-test/list-views-returns-names-in-order ()
  (tab-plus-tests--with-view-list
   (list (make-tab-plus-view :name "default") (make-tab-plus-view :name "work")
         (make-tab-plus-view :name "play"))
   0
   (should (equal (tab-plus-list-views) '("default" "work" "play")))))

(ert-deftest tab-plus-test/num-views-counts-views ()
  (tab-plus-tests--with-view-list
   (list (make-tab-plus-view :name "default") (make-tab-plus-view :name "work")) 0
   (should (eql (tab-plus-num-views) 2))))

;;; `tab-plus-new-view'

(ert-deftest tab-plus-test/new-view-errors-on-duplicate-name ()
  (tab-plus-tests--with-view-list (list (make-tab-plus-view :name "default")) 0
				    (should-error (tab-plus-new-view "default"))))

;;; `tab-plus-close-view-by-name'

(ert-deftest tab-plus-test/close-view-errors-on-last-view ()
  (tab-plus-tests--with-view-list (list (make-tab-plus-view :name "default")) 0
				    (should-error (tab-plus-close-view-by-name "default"))))

;; The first view is no longer special.
(ert-deftest tab-plus-test/close-view-allows-closing-first-view ()
  (tab-plus-tests--with-view-list
   (list (make-tab-plus-view :name "default") (make-tab-plus-view :name "work")) 1
   (tab-plus-close-view-by-name "default")
   (should (equal (tab-plus-list-views) '("work")))
   (should (eql (frame-parameter nil 'tab-line-sel-view) 0))))

(ert-deftest tab-plus-test/close-current-view-selects-previous ()
  (tab-plus-tests--with-view-list
   (list (make-tab-plus-view :name "a") (make-tab-plus-view :name "b")
         (make-tab-plus-view :name "c"))
   1
   (tab-plus-close-view-by-name "b")
   (should (equal (tab-plus-list-views) '("a" "c")))
   (should (eql (frame-parameter nil 'tab-line-sel-view) 0))))

(ert-deftest tab-plus-test/close-earlier-view-keeps-current-selected ()
  (tab-plus-tests--with-view-list
   (list (make-tab-plus-view :name "a") (make-tab-plus-view :name "b")
         (make-tab-plus-view :name "c"))
   2
   (tab-plus-close-view-by-name "a")
   (should (equal (tab-plus-list-views) '("b" "c")))
   (should (eql (frame-parameter nil 'tab-line-sel-view) 1))))

;;; `tab-plus-rename-view'

(ert-deftest tab-plus-test/rename-view-changes-name ()
  (tab-plus-tests--with-view-list
   (list (make-tab-plus-view :name "a") (make-tab-plus-view :name "b")) 0
   (tab-plus-rename-view "a" "z")
   (should (equal (tab-plus-list-views) '("z" "b")))))

(ert-deftest tab-plus-test/rename-view-rejects-duplicate-and-empty ()
  (tab-plus-tests--with-view-list
   (list (make-tab-plus-view :name "a") (make-tab-plus-view :name "b")) 0
   (should-error (tab-plus-rename-view "a" "b"))
   (should-error (tab-plus-rename-view "a" ""))
   (should-error (tab-plus-rename-view "nope" "x"))))

(ert-deftest tab-plus-test/close-view-errors-when-name-not-found ()
  (tab-plus-tests--with-view-list (list (make-tab-plus-view :name "default")) 0
				    (should-error (tab-plus-close-view-by-name "nope"))))

;;; `tab-plus-next-view'/`tab-plus-prev-view' wraparound

(ert-deftest tab-plus-test/next-view-wraps-from-last-to-first ()
  (tab-plus-tests--with-view-list
   (list (make-tab-plus-view :name "default") (make-tab-plus-view :name "work")) 1
   (tab-plus-next-view)
   (should (eql (frame-parameter nil 'tab-line-sel-view) 0))))

(ert-deftest tab-plus-test/prev-view-wraps-from-first-to-last ()
  (tab-plus-tests--with-view-list
   (list (make-tab-plus-view :name "default") (make-tab-plus-view :name "work")) 0
   (tab-plus-prev-view)
   (should (eql (frame-parameter nil 'tab-line-sel-view) 1))))

;;; `tab-plus--buffer-mode'/`tab-plus--buffer-filter'

(ert-deftest tab-plus-test/buffer-mode-returns-major-mode ()
  (with-temp-buffer
    (text-mode)
    (should (eq (tab-plus--buffer-mode (current-buffer)) 'text-mode))))

(ert-deftest tab-plus-test/buffer-filter-true-for-file-buffer ()
  (let* ((file (make-temp-file "tab-plus-test-")))
    (unwind-protect
        (let ((buf (find-file-noselect file)))
          (unwind-protect
              (should (tab-plus--buffer-filter buf))
            (kill-buffer buf)))
      (delete-file file))))

(ert-deftest tab-plus-test/buffer-filter-true-for-whitelisted-mode ()
  (with-temp-buffer
    (text-mode)
    (should (tab-plus--buffer-filter (current-buffer)))))

(ert-deftest tab-plus-test/buffer-filter-false-otherwise ()
  (with-temp-buffer
    (fundamental-mode)
    (should-not (tab-plus--buffer-filter (current-buffer)))))

;;; `tab-plus--filter-buffers-by-group'

(ert-deftest tab-plus-test/filter-buffers-by-group-nil-group-passes-through ()
  (with-temp-buffer
    (let ((bufs (list (current-buffer))))
      (should (equal (tab-plus--filter-buffers-by-group bufs nil) bufs)))))

(ert-deftest tab-plus-test/filter-buffers-by-group-files-keeps-only-file-buffers ()
  (let* ((file (make-temp-file "tab-plus-test-")))
    (unwind-protect
        (let ((file-buf (find-file-noselect file)))
          (unwind-protect
              (with-temp-buffer
                (let ((no-file-buf (current-buffer)))
                  (should (equal (tab-plus--filter-buffers-by-group
                                  (list file-buf no-file-buf) "Files")
                                 (list file-buf)))))
            (kill-buffer file-buf)))
      (delete-file file))))

(ert-deftest tab-plus-test/filter-buffers-by-group-modified-keeps-only-modified ()
  (let* ((file (make-temp-file "tab-plus-test-")))
    (unwind-protect
        (let ((file-buf (find-file-noselect file)))
          (unwind-protect
              (progn
                (with-current-buffer file-buf (insert "x"))
                (with-temp-buffer
                  (let ((unmodified-buf (current-buffer)))
                    (should (equal (tab-plus--filter-buffers-by-group
                                    (list file-buf unmodified-buf) "Modified")
                                   (list file-buf))))))
            (with-current-buffer file-buf (set-buffer-modified-p nil))
            (kill-buffer file-buf)))
      (delete-file file))))

;;; `tab-plus--convert-to-persist-format'/`tab-plus--convert-from-persist-format'

(ert-deftest tab-plus-test/persist-format-round-trips-name-and-buffers ()
  (with-temp-buffer
    (rename-buffer "tab-plus-test-persist-buf" t)
    (let* ((buf (current-buffer))
           (view (make-tab-plus-view :name "work" :buffers (list buf)))
           (persisted (tab-plus--convert-to-persist-format view))
           (restored (tab-plus--convert-from-persist-format persisted)))
      (should (equal (tab-plus-persist-view-name persisted) "work"))
      (should (equal (tab-plus-persist-view-buffernames persisted)
                     '("tab-plus-test-persist-buf")))
      (should (equal (tab-plus-view-name restored) "work"))
      (should (equal (tab-plus-view-buffers restored) (list buf))))))

;;; Tear off: `tab-plus--leave-window', `tab-plus--tear-off-buffer',
;;; `tab-plus--close-tear-off-view'

(ert-deftest tab-plus-test/leave-window-drops-tab-and-switches-away ()
  (let ((other (generate-new-buffer "tab-plus-test-other"))
        (torn (generate-new-buffer "tab-plus-test-torn")))
    (unwind-protect
        (save-window-excursion
          (tab-plus-tests--with-view-list
           (list (make-tab-plus-view :name "default" :buffers (list other torn)))
           0
           (switch-to-buffer other)
           (switch-to-buffer torn)
           (tab-plus--leave-window torn (selected-window))
           (should-not (memq torn (tab-plus--get-buffer-list)))
           (should (memq other (tab-plus--get-buffer-list)))
           (should-not (eq (window-buffer) torn))
           (should (buffer-live-p torn))))
      (kill-buffer other)
      (kill-buffer torn))))

(ert-deftest tab-plus-test/leave-window-resyncs-tab-group-to-new-buffer ()
  ;; Redisplay hasn't run yet when a tab is torn off, so the window's tab
  ;; group would otherwise still be the torn-off buffer's and hide the
  ;; buffer that replaced it. A sentinel stands in for the stale group.
  (let ((term (generate-new-buffer "tab-plus-test-term"))
        (torn (generate-new-buffer "tab-plus-test-torn")))
    (unwind-protect
        (save-window-excursion
          (tab-plus-tests--with-view-list
           (list (make-tab-plus-view :name "default" :buffers (list term torn)))
           0
           (with-current-buffer term (text-mode))
           (switch-to-buffer term)
           (switch-to-buffer torn)
           (set-window-parameter nil 'tab-line-group "stale-group")
           ;; Only the explicit resync may update the group here, not the
           ;; hook that redisplay would normally run.
           (cl-letf (((symbol-function 'tab-plus-buffer-project-root)
                      (lambda (_b) nil))
                     (window-buffer-change-functions nil)
                     (window-selection-change-functions nil))
             (tab-plus--leave-window torn (selected-window)))
           (should (eq (window-buffer) term))
           (should (equal (window-parameter nil 'tab-line-group)
                          (tab-line-tabs-buffer-group-name term)))))
      (set-window-parameter nil 'tab-line-group nil)
      (kill-buffer term)
      (kill-buffer torn))))

(ert-deftest tab-plus-test/auto-track-prefers-project-group ()
  (let ((buf (generate-new-buffer "tab-plus-test-track")))
    (unwind-protect
        (save-window-excursion
          (tab-plus-tests--with-view-list
           (list (make-tab-plus-view :name "default" :buffers (list buf)))
           0
           (switch-to-buffer buf)
           (with-current-buffer buf (text-mode))
           (cl-letf (((symbol-function 'tab-plus-buffer-project-root)
                      (lambda (_b) "/proj/")))
             (set-window-parameter nil 'tab-line-group nil)
             (tab-plus--auto-track-selected-window)
             (should (equal (window-parameter nil 'tab-line-group) "Project")))
           (cl-letf (((symbol-function 'tab-plus-buffer-project-root)
                      (lambda (_b) nil)))
             (set-window-parameter nil 'tab-line-group nil)
             (tab-plus--auto-track-selected-window)
             (should (equal (window-parameter nil 'tab-line-group)
                            (tab-line-tabs-buffer-group-name buf))))))
      (set-window-parameter nil 'tab-line-group nil)
      (kill-buffer buf))))

(ert-deftest tab-plus-test/tear-off-buffer-creates-numbered-views ()
  ;; Batch Emacs can't create a second frame, so `make-frame' is stubbed
  ;; to hand back the selected one.
  (let ((one (generate-new-buffer "tab-plus-test-one"))
        (two (generate-new-buffer "tab-plus-test-two")))
    (unwind-protect
        (save-window-excursion
          (tab-plus-tests--with-view-list
           (list (make-tab-plus-view :name "default" :buffers (list one two)))
           0
           (cl-letf (((symbol-function 'make-frame) (lambda (&rest _) (selected-frame)))
                     ((symbol-function 'select-frame-set-input-focus) #'ignore)
                     ((symbol-function 'redisplay) #'ignore)
                     ((symbol-function 'tab-plus--leave-window) #'ignore))
             (tab-plus--tear-off-buffer one (selected-window))
             (should (equal (frame-parameter nil 'tab-plus-tear-off-view) "tear off[1]"))
             (tab-plus--tear-off-buffer two (selected-window))
             (should (equal (frame-parameter nil 'tab-plus-tear-off-view) "tear off[2]")))
           (should (equal (tab-plus-list-views) '("default" "tear off[1]" "tear off[2]")))
           (should (equal (tab-plus-view-buffers (tab-plus--get-view-by-name "tear off[1]"))
                          (list one)))
           (should (equal (tab-plus-view-buffers (tab-plus--get-view-by-name "tear off[2]"))
                          (list two)))
           (should (eql (frame-parameter nil 'tab-line-sel-view) 2))))
      (set-frame-parameter nil 'tab-plus-tear-off-view nil)
      (kill-buffer one)
      (kill-buffer two))))

(ert-deftest tab-plus-test/tear-off-buffer-reuses-lowest-free-number ()
  (let ((buf (generate-new-buffer "tab-plus-test-buf")))
    (unwind-protect
        (save-window-excursion
          (tab-plus-tests--with-view-list
           (list (make-tab-plus-view :name "default")
                 (make-tab-plus-view :name "tear off[1]")
                 (make-tab-plus-view :name "tear off[3]"))
           0
           (cl-letf (((symbol-function 'make-frame) (lambda (&rest _) (selected-frame)))
                     ((symbol-function 'select-frame-set-input-focus) #'ignore)
                     ((symbol-function 'redisplay) #'ignore)
                     ((symbol-function 'tab-plus--leave-window) #'ignore))
             (tab-plus--tear-off-buffer buf (selected-window)))
           (should (member "tear off[2]" (tab-plus-list-views)))))
      (set-frame-parameter nil 'tab-plus-tear-off-view nil)
      (kill-buffer buf))))

(ert-deftest tab-plus-test/close-tear-off-view-removes-the-frames-view ()
  (tab-plus-tests--with-view-list
   (list (make-tab-plus-view :name "default")
         (make-tab-plus-view :name "tear off[1]")
         (make-tab-plus-view :name "tear off[2]"))
   0
   (unwind-protect
       (progn
         (set-frame-parameter nil 'tab-plus-tear-off-view "tear off[1]")
         (tab-plus--close-tear-off-view (selected-frame))
         (should (equal (tab-plus-list-views) '("default" "tear off[2]"))))
     (set-frame-parameter nil 'tab-plus-tear-off-view nil))))

(ert-deftest tab-plus-test/close-tear-off-view-ignores-ordinary-frames ()
  (tab-plus-tests--with-view-list
   (list (make-tab-plus-view :name "default")
         (make-tab-plus-view :name "work"))
   0
   (set-frame-parameter nil 'tab-plus-tear-off-view nil)
   (tab-plus--close-tear-off-view (selected-frame))
   (should (equal (tab-plus-list-views) '("default" "work")))))

(ert-deftest tab-plus-test/close-tear-off-view-is-a-delete-frame-hook ()
  (unwind-protect
      (progn
        (tab-plus-mode 1)
        (should (memq 'tab-plus--close-tear-off-view delete-frame-functions)))
    (tab-plus-mode -1)))

(ert-deftest tab-plus-test/mode-installs-and-restores-settings ()
  (let* ((was-on tab-plus-mode)
         ;; init.el turns the mode on; capture the stock settings, not ours.
         (_ (when was-on (tab-plus-mode -1)))
         (old-tabs-fn tab-line-tabs-function)
         (old-skip switch-to-prev-buffer-skip)
         (old-exclude tab-line-exclude-modes)
         (old-global global-tab-line-mode)
         (old-drag (keymap-lookup tab-line-tab-map tab-plus--drag-key nil t)))
    (unwind-protect
        (progn
          (tab-plus-mode 1)
          (should (eq tab-line-tabs-function #'tab-plus--get-tabs))
          (should (eq switch-to-prev-buffer-skip #'tab-plus--skip-foreign-buffer))
          ;; dape modes are appended on top of the configured list.
          (should (cl-subsetp tab-plus-exclude-modes tab-line-exclude-modes))
          (should global-tab-line-mode)
          (should (advice-member-p #'tab-plus--close-tab-advice 'tab-line-close-tab))
          (should (eq (keymap-lookup tab-line-tab-map tab-plus--drag-key)
                      #'tab-plus-mouse-move-tab))
          (tab-plus-mode -1)
          (should (eq tab-line-tabs-function old-tabs-fn))
          (should (eq switch-to-prev-buffer-skip old-skip))
          (should (equal tab-line-exclude-modes old-exclude))
          (should (eq global-tab-line-mode old-global))
          (should-not (advice-member-p #'tab-plus--close-tab-advice 'tab-line-close-tab))
          (should-not (memq 'tab-plus--close-tear-off-view delete-frame-functions))
          (should (eq (keymap-lookup tab-line-tab-map tab-plus--drag-key nil t) old-drag)))
      (tab-plus-mode (if was-on 1 -1)))))

;;; `tab-plus--close-tab'

(defun tab-plus-tests--click-event (window buffer)
  "Return a fake tab-line mouse-1 event in WINDOW on BUFFER's tab."
  (let ((tab `(tab (buffer . ,buffer))))
    (list 'mouse-1 (list window 'tab-line '(0 . 0) 0
                         (cons (propertize "xxxxxxxx" 'tab tab) 0)
                         0 '(0 . 0) nil '(0 . 0) '(0 . 0)))))

(defmacro tab-plus-tests--with-close-setup (vars &rest body)
  "Run BODY with VARS (BUF OTHER WIN1 WIN2) bound to a two-window split.
The view holds both buffers, and every window's stock tab history lists BUF,
like windows that both visited it earlier."
  (declare (indent 1))
  (cl-destructuring-bind (buf other win1 win2) vars
    `(let ((,buf (generate-new-buffer " *tp-close*"))
           (,other (generate-new-buffer " *tp-other*")))
       (unwind-protect
           (save-window-excursion
             (delete-other-windows)
             (let* ((,win1 (selected-window))
                    (,win2 (split-window)))
               (set-window-buffer ,win1 ,other)
               (set-window-buffer ,win2 ,other)
               (tab-plus-tests--with-view-list
                   (list (make-tab-plus-view :name "t" :buffers (list ,buf ,other))) 0
                 (cl-letf (((symbol-function 'tab-line-tabs-window-buffers)
                            (lambda () (list ,buf ,other))))
                   ,@body))))
         (when (buffer-live-p ,buf) (kill-buffer ,buf))
         (kill-buffer ,other)))))

(ert-deftest tab-plus-test/close-tab-kills-buffer-only-in-stale-window-history ()
  (tab-plus-tests--with-close-setup (buf other win1 win2)
    (tab-plus--close-tab (tab-plus-tests--click-event win1 buf))
    (should-not (buffer-live-p buf))))

(ert-deftest tab-plus-test/close-tab-keeps-buffer-shown-in-another-window ()
  (tab-plus-tests--with-close-setup (buf other win1 win2)
    (set-window-buffer win1 buf)
    (set-window-buffer win2 buf)
    (tab-plus--close-tab (tab-plus-tests--click-event win1 buf))
    (should (buffer-live-p buf))
    (should (eq (window-buffer win2) buf))
    (should-not (eq (window-buffer win1) buf))))

(ert-deftest tab-plus-test/show-neighbor-tab-stays-in-displayed-tabs ()
  (let ((a (generate-new-buffer " *tp-a*"))
        (hidden (generate-new-buffer " *tp-hidden*"))
        (c (generate-new-buffer " *tp-c*")))
    (unwind-protect
        (save-window-excursion
          (delete-other-windows)
          (set-window-buffer nil a)
          (let ((tab-line-tabs-function
                 (lambda () (list `(tab (buffer . ,a)) `(tab (buffer . ,c))))))
            (with-selected-window (selected-window)
              (tab-plus--show-neighbor-tab a)
              (should (eq (window-buffer) c)))))
      (mapc #'kill-buffer (list a hidden c)))))

;; `tab-plus--git-state' runs from every tab-line render, so it must only read a
;; cache and start an asynchronous `git status'; the sentinel fills the cache in.
(defun tab-plus-tests--wait-git (buffer)
  "Wait for the git process of BUFFER to finish."
  (let ((deadline (+ (float-time) 10)))
    (while (and (buffer-local-value 'tab-plus--git-process buffer)
                (process-live-p (buffer-local-value 'tab-plus--git-process buffer))
                (< (float-time) deadline))
      (accept-process-output nil 0.05))
    ;; let the sentinel run
    (accept-process-output nil 0.05)))

(defmacro tab-plus-tests--with-git-repo (&rest body)
  "Run BODY with `repo' bound to a fresh git repository with one committed file."
  (declare (indent 0))
  `(let* ((repo (file-name-as-directory (make-temp-file "tab-plus-git-" t)))
          (default-directory repo))
     (unwind-protect
         (progn
           (dolist (cmd '(("init" "-q") ("config" "user.email" "t@example.com")
                          ("config" "user.name" "t") ("config" "commit.gpgsign" "false")))
             (apply #'call-process "git" nil nil nil cmd))
           (with-temp-file (expand-file-name "a.txt" repo) (insert "one\n"))
           (call-process "git" nil nil nil "add" "a.txt")
           (call-process "git" nil nil nil "commit" "-q" "-m" "init")
           ,@body)
       (delete-directory repo t))))

(defun tab-plus-tests--git-state-of (file)
  "Visit FILE, wait for the async check, and return its git state."
  (let ((buf (find-file-noselect file)))
    (unwind-protect
        (with-current-buffer buf
          (setq tab-plus-git-state-cache nil)
          (should (null (tab-plus--git-state buf)))
          (tab-plus-tests--wait-git buf)
          (tab-plus--git-state buf))
      (kill-buffer buf))))

(ert-deftest tab-plus-test/parse-git-status ()
  (should (eq (tab-plus--parse-git-status "") 'up-to-date))
  (should (eq (tab-plus--parse-git-status " M a.txt\n") 'edited))
  (should (eq (tab-plus--parse-git-status "M  a.txt\n") 'edited))
  (should (eq (tab-plus--parse-git-status "A  a.txt\n") 'edited))
  (should (eq (tab-plus--parse-git-status "UU a.txt\n") 'needs-merge))
  (should (eq (tab-plus--parse-git-status "AA a.txt\n") 'needs-merge))
  (should (eq (tab-plus--parse-git-status "DU a.txt\n") 'needs-merge))
  (should (null (tab-plus--parse-git-status "?? a.txt\n")))
  (should (null (tab-plus--parse-git-status "!! a.txt\n"))))

(ert-deftest tab-plus-test/git-state-up-to-date-and-edited ()
  (tab-plus-tests--with-git-repo
    (let ((file (expand-file-name "a.txt" repo)))
      (should (eq (tab-plus-tests--git-state-of file) 'up-to-date))
      (with-temp-file file (insert "two\n"))
      (should (eq (tab-plus-tests--git-state-of file) 'edited)))))

(ert-deftest tab-plus-test/git-state-untracked-is-nil ()
  (tab-plus-tests--with-git-repo
    (let ((file (expand-file-name "new.txt" repo)))
      (with-temp-file file (insert "x\n"))
      (should (null (tab-plus-tests--git-state-of file))))))

(ert-deftest tab-plus-test/git-state-needs-merge-on-conflict ()
  (tab-plus-tests--with-git-repo
    (let ((file (expand-file-name "a.txt" repo))
          (base (string-trim (shell-command-to-string "git rev-parse --abbrev-ref HEAD"))))
      (call-process "git" nil nil nil "checkout" "-q" "-b" "other")
      (with-temp-file file (insert "other\n"))
      (call-process "git" nil nil nil "commit" "-q" "-am" "other")
      (call-process "git" nil nil nil "checkout" "-q" base)
      (with-temp-file file (insert "base\n"))
      (call-process "git" nil nil nil "commit" "-q" "-am" "base")
      (call-process "git" nil nil nil "merge" "-q" "other")
      (should (eq (tab-plus-tests--git-state-of file) 'needs-merge)))))

(ert-deftest tab-plus-test/git-state-nil-outside-repo ()
  (let* ((dir (file-name-as-directory (make-temp-file "tab-plus-norepo-" t)))
         (file (expand-file-name "a.txt" dir))
         (process-environment (cons "GIT_CEILING_DIRECTORIES=/" process-environment)))
    (unwind-protect
        (progn (with-temp-file file (insert "x\n"))
               (should (null (tab-plus-tests--git-state-of file))))
      (delete-directory dir t))))

(ert-deftest tab-plus-test/git-state-nil-when-directory-deleted ()
  (let ((dir (make-temp-file "tab-plus-tests-" t)))
    (unwind-protect
        (with-temp-buffer
          (setq buffer-file-name (expand-file-name "a.txt" dir))
          (setq default-directory (file-name-as-directory dir))
          (delete-directory dir t)
          (should (null (tab-plus--git-state (current-buffer))))
          (should (null tab-plus--git-process)))
      (when (file-exists-p dir) (delete-directory dir t)))))

(ert-deftest tab-plus-test/git-state-cached-for-ttl ()
  (let ((starts 0))
    (with-temp-buffer
      (setq buffer-file-name (expand-file-name "a.txt" temporary-file-directory))
      (setq tab-plus-git-state-cache (cons 'edited (float-time)))
      (cl-letf (((symbol-function 'make-process)
                 (lambda (&rest _) (cl-incf starts) nil)))
        (should (eq (tab-plus--git-state (current-buffer)) 'edited))
        (should (= starts 0))
        ;; Stale entries are still returned while a refresh starts.
        (setq tab-plus-git-state-cache
              (cons 'edited (- (float-time) tab-plus-git-state-cache-ttl 1)))
        (should (eq (tab-plus--git-state (current-buffer)) 'edited))
        (should (= starts 1))))))

(ert-deftest tab-plus-test/git-refresh-after-save-updates-state ()
  (tab-plus-tests--with-git-repo
    (let* ((file (expand-file-name "a.txt" repo))
           (buf (find-file-noselect file)))
      (unwind-protect
          (with-current-buffer buf
            (setq tab-plus-git-state-cache nil)
            (tab-plus--git-state buf)
            (tab-plus-tests--wait-git buf)
            (should (eq (car tab-plus-git-state-cache) 'up-to-date))
            (add-hook 'after-save-hook #'tab-plus--git-refresh-after-save nil t)
            (erase-buffer) (insert "changed\n")
            (save-buffer)
            (tab-plus-tests--wait-git buf)
            (should (eq (car tab-plus-git-state-cache) 'edited)))
        (kill-buffer buf)))))

(ert-deftest tab-plus-test/git-sentinel-ignores-superseded-process ()
  (with-temp-buffer
    (let ((buf (current-buffer))
          (old (make-pipe-process :name "tab-plus-test-old" :noquery t))
          (new (make-pipe-process :name "tab-plus-test-new" :noquery t)))
      (unwind-protect
          (progn
            (setq tab-plus-git-state-cache (cons 'edited 0)
                  tab-plus--git-process new)
            (cl-letf (((symbol-function 'process-live-p) (lambda (_) nil))
                      ((symbol-function 'process-buffer) (lambda (_) nil)))
              (tab-plus--git-sentinel old buf))
            (should (eq (car tab-plus-git-state-cache) 'edited))
            (should (eq tab-plus--git-process new)))
        (delete-process old) (delete-process new)))))

(ert-deftest tab-plus-test/git-sentinel-redraws-only-on-change ()
  (let ((redraws 0))
    (with-temp-buffer
      (let ((buf (current-buffer))
            (proc (make-pipe-process :name "tab-plus-test-dummy" :noquery t)))
        (unwind-protect
            (cl-letf (((symbol-function 'force-mode-line-update)
                       (lambda (&rest _) (cl-incf redraws)))
                      ((symbol-function 'process-live-p) (lambda (_) nil))
                      ((symbol-function 'process-status) (lambda (_) 'exit))
                      ((symbol-function 'process-exit-status) (lambda (_) 0)))
              (setq tab-plus-git-state-cache nil
                    tab-plus--git-process proc)
              (let ((pbuf (generate-new-buffer " *t*" t)))
                (with-current-buffer pbuf (insert " M a.txt\n"))
                (cl-letf (((symbol-function 'process-buffer) (lambda (_) pbuf)))
                  (tab-plus--git-sentinel proc buf)))
              (should (eq (car tab-plus-git-state-cache) 'edited))
              (should (= redraws 1))
              (setq tab-plus--git-process proc)
              (let ((pbuf (generate-new-buffer " *t*" t)))
                (with-current-buffer pbuf (insert " M a.txt\n"))
                (cl-letf (((symbol-function 'process-buffer) (lambda (_) pbuf)))
                  (tab-plus--git-sentinel proc buf)))
              (should (= redraws 1)))
          (delete-process proc))))))

(provide 'tab-plus-tests)

;;; Tear off view

(ert-deftest tab-plus-test/tear-off-view-errors-with-single-view ()
  (tab-plus-tests--with-view-list (list (make-tab-plus-view :name "default")) 0
    (should-error (tab-plus-tear-off-view "default") :type 'user-error)))

(ert-deftest tab-plus-test/tear-off-view-errors-on-unknown-view ()
  (tab-plus-tests--with-view-list
      (list (make-tab-plus-view :name "default") (make-tab-plus-view :name "a")) 0
    (should-error (tab-plus-tear-off-view "nope"))))

(ert-deftest tab-plus-test/view-tab-carries-view-name ()
  (tab-plus-tests--with-view-list
      (list (make-tab-plus-view :name "default") (make-tab-plus-view :name "a")) 0
    (should (equal "default" (alist-get 'view (tab-plus--make-view-tab "default" "default"))))
    (should (equal "a" (alist-get 'view (tab-plus--make-view-tab "default" "a"))))))

;;; Quick command (input row beside the new-view button)

(defun tab-plus-tests--click (window x y object-x object-w)
  "Return a mouse-1 event on the tab-line of WINDOW at X, Y.
The clicked object is OBJECT-W wide with the click OBJECT-X pixels into it."
  (list 'mouse-1 (list window 'tab-line (cons x y) 0 nil 0 '(0 . 0) nil
                       (cons object-x 0) (cons object-w 10))))

(ert-deftest tab-plus-test/quick-command-read-returns-input ()
  (cl-letf (((symbol-function 'read-string) (lambda (&rest _) "name")))
    (should (equal "name" (tab-plus--quick-command-read "P: ")))))

(ert-deftest tab-plus-test/quick-command-read-nil-on-empty-input ()
  (cl-letf (((symbol-function 'read-string) (lambda (&rest _) "")))
    (should-not (tab-plus--quick-command-read "P: "))))

(ert-deftest tab-plus-test/quick-command-read-nil-on-quit ()
  (cl-letf (((symbol-function 'read-string) (lambda (&rest _) (signal 'quit nil))))
    (should-not (tab-plus--quick-command-read "P: "))))

(ert-deftest tab-plus-test/quick-command-read-installs-style-hook-only-when-styled ()
  (let (seen)
    (cl-letf (((symbol-function 'read-string)
               (lambda (&rest _)
                 (push (and (memq 'tab-plus--quick-command-style
                                  minibuffer-setup-hook)
                            t)
                       seen)
                 "x")))
      (tab-plus--quick-command-read "P: ")
      (tab-plus--quick-command-read "P: " t))
    (should (equal '(t nil) seen))
    (should-not (memq 'tab-plus--quick-command-style minibuffer-setup-hook))))

(ert-deftest tab-plus-test/quick-command-falls-back-before-emacs-31 ()
  (let ((emacs-major-version 30) prompt-seen)
    (cl-letf (((symbol-function 'read-string)
               (lambda (p &rest _) (setq prompt-seen p) "plain"))
              ((symbol-function 'make-frame)
               (lambda (&rest _) (error "no child frame before Emacs 31"))))
      (should (equal "plain" (tab-plus-quick-command "Name: " '(5 . 5) 24)))
      (should (equal "Name: " prompt-seen)))))

(ert-deftest tab-plus-test/quick-command-style-recolors-only-the-prompt-gap ()
  (with-temp-buffer
    (insert (propertize "Name: " 'face 'minibuffer-prompt) "abc")
    (cl-letf (((symbol-function 'minibuffer-prompt-end) (lambda () 7))
              ((symbol-function 'face-remap-add-relative)
               (lambda (&rest args) (push args face-remapping-alist))))
      (tab-plus--quick-command-style))
    (should (eq 'minibuffer-prompt (get-text-property 5 'face)))
    (let ((gap (get-text-property 6 'face)))
      (should (plist-member gap :background))
      (should (plist-member gap :foreground))
      (should (stringp (plist-get gap :foreground)))
      (should (stringp (plist-get gap :background))))
    (should (assq 'minibuffer-prompt face-remapping-alist))))

(ert-deftest tab-plus-test/event-object-end-is-right-of-clicked-object ()
  (let* ((win (selected-window))
         (edges (window-pixel-edges win))
         (end (tab-plus--event-object-end
               (tab-plus-tests--click win 134 15 11 21))))
    (should (equal (cons (+ (nth 0 edges) (- 134 11) 21) (nth 1 edges)) end))))

(ert-deftest tab-plus-test/event-object-end-nil-without-window ()
  (should-not (tab-plus--event-object-end
               (tab-plus-tests--click nil 134 15 11 21))))

(ert-deftest tab-plus-test/prompt-new-view-passes-click-position-and-height ()
  (let* ((win (selected-window)) args created)
    (cl-letf (((symbol-function 'tab-plus-quick-command)
               (lambda (&rest a) (setq args a) "fresh"))
              ((symbol-function 'tab-plus-new-view)
               (lambda (n) (setq created n)))
              ((symbol-function 'window-tab-line-height) (lambda (&rest _) 24)))
      (tab-plus-prompt-new-view (tab-plus-tests--click win 134 15 11 21)))
    (should (equal "fresh" created))
    (should (equal (tab-plus--event-object-end
                    (tab-plus-tests--click win 134 15 11 21))
                   (nth 1 args)))
    (should (= 24 (nth 2 args)))))

(ert-deftest tab-plus-test/prompt-new-view-without-click-passes-no-position ()
  (let (args)
    (cl-letf (((symbol-function 'tab-plus-quick-command)
               (lambda (&rest a) (setq args a) nil)))
      (tab-plus-prompt-new-view nil))
    (should (equal '("New view name: " nil nil) args))))

(ert-deftest tab-plus-test/prompt-new-view-creates-nothing-when-aborted ()
  (let (created)
    (cl-letf (((symbol-function 'tab-plus-quick-command) (lambda (&rest _) nil))
              ((symbol-function 'tab-plus-new-view)
               (lambda (n) (setq created n))))
      (tab-plus-prompt-new-view nil))
    (should-not created)))

(ert-deftest tab-plus-test/tab-line-visibility-untouched-while-quick-command-open ()
  (save-window-excursion
    (delete-other-windows)
    (let* ((a (selected-window))
           (b (split-window)))
      (set-window-parameter a 'tab-line-format nil)
      (set-window-parameter b 'tab-line-format nil)
      (let ((tab-plus--quick-command-active t))
        (tab-plus--update-tab-line-visibility (selected-frame)))
      (should-not (window-parameter b 'tab-line-format))
      (let ((tab-plus--quick-command-active nil))
        (tab-plus--update-tab-line-visibility (selected-frame)))
      (should (eq 'none (window-parameter b 'tab-line-format))))))

(defmacro tab-plus-tests--with-quick-frame (spec &rest body)
  "Run BODY inside the child frame `tab-plus-quick-command' opens.
SPEC is (FRAME-VAR PROMPT POSITION HEIGHT); FRAME-VAR is bound to the child
frame for BODY.  Return the frame count before and after as (BEFORE . AFTER)."
  (declare (indent 1))
  (let ((n (make-symbol "n")))
    `(let ((,n (length (frame-list))) (active-seen nil))
       (cl-letf (((symbol-function 'tab-plus--quick-command-read)
                  (lambda (&rest _)
                    (let ((,(nth 0 spec) (seq-find #'frame-parent (frame-list))))
                      (setq active-seen tab-plus--quick-command-active)
                      ,@body)
                    "ok"))
                 ((symbol-function 'select-frame-set-input-focus) #'ignore))
         (should (equal "ok" (tab-plus-quick-command ,@(cdr spec)))))
       (should active-seen)
       (should-not tab-plus--quick-command-active)
       (should (= ,n (length (frame-list)))))))

(ert-deftest tab-plus-test/quick-command-frame-sits-at-position-and-is-deleted ()
  (skip-unless (display-graphic-p))
  (let* ((parent (selected-frame))
         (x (/ (frame-pixel-width parent) 4)))
    (tab-plus-tests--with-quick-frame (f "P: " (cons x 3) 40)
      (should (eq parent (frame-parent f)))
      (should (= x (nth 0 (frame-edges f 'outer-edges))))
      (should (<= 3 (nth 1 (frame-edges f 'outer-edges))))
      (should (<= (frame-pixel-height f) 40))
      (should (<= (frame-pixel-width f) (- (frame-pixel-width parent) x))))))

(ert-deftest tab-plus-test/quick-command-frame-moves-below-row-when-cramped ()
  (skip-unless (display-graphic-p))
  (let* ((parent (selected-frame))
         (x (- (frame-pixel-width parent) 10)))
    (tab-plus-tests--with-quick-frame (f "P: " (cons x 2) 30)
      (should (<= 32 (nth 1 (frame-edges f 'outer-edges))))
      (should (<= 0 (nth 0 (frame-edges f 'outer-edges))))
      (should (<= (nth 2 (frame-edges f 'outer-edges))
                  (frame-pixel-width parent))))))

(ert-deftest tab-plus-test/quick-command-frame-defaults-below-tab-line ()
  (skip-unless (display-graphic-p))
  (let ((top (nth 1 (window-pixel-edges)))
        (tab-height (window-tab-line-height)))
    (tab-plus-tests--with-quick-frame (f "P: " nil nil)
      (should (<= (+ top tab-height) (nth 1 (frame-edges f 'outer-edges)))))))

(ert-deftest tab-plus-test/quick-command-frame-uses-tab-line-font ()
  (skip-unless (display-graphic-p))
  (tab-plus-tests--with-quick-frame (f "P: " '(0 . 0) nil)
    (should (equal (face-attribute 'tab-line :family nil t)
                   (face-attribute 'default :family f)))))

(ert-deftest tab-plus-test/quick-command-frame-deleted-when-read-quits ()
  (skip-unless (display-graphic-p))
  (let ((n (length (frame-list))))
    (cl-letf (((symbol-function 'tab-plus--quick-command-read)
               (lambda (&rest _) (signal 'quit nil)))
              ((symbol-function 'select-frame-set-input-focus) #'ignore))
      (should (eq 'quit (condition-case nil
                            (tab-plus-quick-command "P: " '(0 . 0) 24)
                          (quit 'quit)))))
    (should (= n (length (frame-list))))
    (should-not tab-plus--quick-command-active)))

;;; Related projects

(ert-deftest tab-plus-test/related-roots-and-membership ()
  (let* ((dir (make-temp-file "tp-rel" t))
         (a (file-name-as-directory (expand-file-name "a" dir)))
         (b (file-name-as-directory (expand-file-name "b" dir)))
         (c (file-name-as-directory (expand-file-name "c" dir)))
         (tab-plus-related-projects-file (expand-file-name "rel.eld" dir))
         (tab-plus--related-projects-cache nil)
         (bufs nil))
    (unwind-protect
        (progn
          (dolist (d (list a b c)) (make-directory d t))
          (with-temp-file tab-plus-related-projects-file
            (prin1 (list (list a b)) (current-buffer)))
          (should (equal (tab-plus--related-roots a) (list a b)))
          (should (equal (tab-plus--related-roots b) (list b a)))
          (should (equal (tab-plus--related-roots c) (list c)))
          (let ((ba (generate-new-buffer "tp-a"))
                (bb (generate-new-buffer "tp-b"))
                (bc (generate-new-buffer "tp-c")))
            (setq bufs (list ba bb bc))
            (with-current-buffer ba (setq default-directory a))
            (with-current-buffer bb (setq default-directory b))
            (with-current-buffer bc (setq default-directory c))
            (should (tab-plus--buffer-in-project-p bb a))
            (should (tab-plus--buffer-in-project-p ba b))
            (should-not (tab-plus--buffer-in-project-p bc a))
            (should-not (tab-plus--buffer-in-project-p ba c))))
      (mapc #'kill-buffer bufs)
      (delete-directory dir t))))

(ert-deftest tab-plus-test/related-roots-missing-file ()
  (let ((tab-plus-related-projects-file "/nonexistent/related.eld")
        (tab-plus--related-projects-cache nil))
    (should (equal (tab-plus--related-roots "/x/") '("/x/")))))

(ert-deftest tab-plus-test/relate-projects-merges-groups ()
  (let* ((dir (make-temp-file "tp-rel" t))
         (tab-plus-related-projects-file (expand-file-name "rel.eld" dir))
         (tab-plus--related-projects-cache nil))
    (unwind-protect
        (progn
          (with-temp-file tab-plus-related-projects-file
            (prin1 '(("/a1/" "/a2/") ("/b1/" "/b2/") ("/c1/" "/c2/") ("/d1/")) (current-buffer)))
          (tab-plus-relate-projects '("/a2/" "/b1/"))
          (let ((groups (tab-plus--related-project-groups)))
            (should (= (length groups) 3))
            (should (equal (sort (copy-sequence (tab-plus--related-roots "/a1/")) #'string<)
                           '("/a1/" "/a2/" "/b1/" "/b2/")))
            (should (equal (tab-plus--related-roots "/c1/") '("/c1/" "/c2/"))))
          ;; bridging two existing groups plus a brand-new project
          (tab-plus-relate-projects '("/b2/" "/c1/" "/new/"))
          (should (= (length (tab-plus--related-project-groups)) 2))
          (should (= (length (tab-plus--related-roots "/new/")) 7))
          (should-error (tab-plus-relate-projects '("/only/")) :type 'user-error))
      (delete-directory dir t))))
