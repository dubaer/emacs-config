;;; package -- Summary
;;; Commentary:

(setq inferior-lisp-program "/opt/sbcl/bin/sbcl")

(require 'package)
(setq package-archives '(("melpa" . "https://melpa.org/packages/")
                         ("elpa" . "https://elpa.gnu.org/packages/")
                         ("nongnu" . "https://elpa.nongnu.org/nongnu/")))
(package-initialize)

(unless (package-installed-p 'use-package)
  (unless package-archive-contents
    (package-refresh-contents))
  (package-install 'use-package))

(require 'use-package)
(setq use-package-always-ensure nil)

;; Python uses Emacs 30's built-in python-mode, Eglot, Flymake, and completion.
(setq python-shell-interpreter "python3")

(defun my/open-python-folder ()
  "Open ~/python in Dired."
  (interactive)
  (dired (expand-file-name "~/python")))

(global-set-key (kbd "C-c p") #'my/open-python-folder)

;; Org Mode workflow, based on james-stoup/emacs-org-mode-tutorial.
(use-package org
  :ensure nil
  :bind (("C-c l" . org-store-link)
         ("C-c a" . org-agenda)
         ("C-c c" . org-capture))
  :hook ((org-mode . org-indent-mode)
         (org-mode . visual-line-mode))
  :config
  (setq org-directory (expand-file-name "~/org")
        org-default-notes-file (expand-file-name "notes.org" org-directory)
        org-agenda-files (list org-directory)
        org-startup-indented t
        org-hide-leading-stars t
        org-hide-emphasis-markers t
        org-return-follows-link t
        org-log-done 'time
        org-log-into-drawer t
        org-agenda-skip-deadline-if-done t
        org-todo-keywords
        '((sequence "TODO(t)" "PLANNING(p)" "IN-PROGRESS(i@/!)"
                    "VERIFYING(v!)" "BLOCKED(b@)" "|"
                    "DONE(d!)" "OBE(o@!)" "WONT-DO(w@/!)"))
        org-todo-keyword-faces
        '(("TODO" . (:foreground "GoldenRod" :weight bold))
          ("PLANNING" . (:foreground "DeepPink" :weight bold))
          ("IN-PROGRESS" . (:foreground "cyan3" :weight bold))
          ("VERIFYING" . (:foreground "DarkOrange" :weight bold))
          ("BLOCKED" . (:foreground "red" :weight bold))
          ("DONE" . (:foreground "LimeGreen" :weight bold))
          ("OBE" . (:foreground "LimeGreen" :weight bold))
          ("WONT-DO" . (:foreground "LimeGreen" :weight bold)))
        org-tag-alist
        '((:startgroup) ("@bug" . ?b) ("@feature" . ?u) ("@spike" . ?s)
          (:endgroup) ("@research" . ?r) ("@emergency" . ?e)
          ("backend" . ?k) ("frontend" . ?f) ("QA" . ?q)
          ("CRITICAL" . ?x) ("obstacle" . ?o) ("meeting" . ?m)
          ("planning" . ?p) ("accomplishment" . ?a))
        org-tag-faces
        '(("planning" . (:foreground "medium purple" :weight bold))
          ("backend" . (:foreground "royal blue" :weight bold))
          ("frontend" . (:foreground "forest green" :weight bold))
          ("QA" . (:foreground "sienna" :weight bold))
          ("meeting" . (:foreground "goldenrod" :weight bold))
          ("CRITICAL" . (:foreground "red" :weight bold)))
        org-capture-templates
        '(("j" "Work log" entry (file+olp+datetree "work-log.org")
           "* %? :accomplishment:" :empty-lines 0)
          ("n" "Note" entry (file+headline "notes.org" "Random Notes")
           "** %?\n:Created: %T" :empty-lines 1)
          ("g" "General task" entry (file+headline "todos.org" "General Tasks")
           "* TODO [#B] %?\n:PROPERTIES:\n:Created: %T\n:END:" :empty-lines 1)
          ("c" "Code task" entry (file+headline "todos.org" "Code Related Tasks")
           "* TODO [#B] %?\n:PROPERTIES:\n:Created: %T\n:END:\n%i\n%a\nProposed solution: " :empty-lines 1)
          ("m" "Meeting" entry (file+olp+datetree "meetings.org")
           "* %? :meeting:%^g\n:PROPERTIES:\n:Created: %T\n:END:\n** Attendees\n- \n** Notes\n\n** Action Items\n*** TODO [#A] "
           :tree-type week :clock-in t :clock-resume t :empty-lines 1))
        org-agenda-custom-commands
        '(("d" "Daily agenda and tasks"
           ((agenda "" ((org-agenda-span 7)))
            (tags-todo "PRIORITY=\"A\""
                       ((org-agenda-overriding-header "High-priority tasks")))
            (todo "TODO|PLANNING|IN-PROGRESS|VERIFYING|BLOCKED"
                  ((org-agenda-overriding-header "All unfinished tasks")))))))

  (define-key org-mode-map (kbd "C-c <up>") #'org-priority-up)
  (define-key org-mode-map (kbd "C-c <down>") #'org-priority-down)
  (define-key org-mode-map (kbd "C-c C-g C-r") #'org-shiftmetaright))

;; C/C++ and Python development with the built-in Eglot client.
(use-package eglot
  :ensure nil
  :commands (eglot eglot-ensure)
  :hook ((c-mode . eglot-ensure)
         (c++-mode . eglot-ensure)
         (python-mode . eglot-ensure)
         (python-ts-mode . eglot-ensure))
  :config
  (add-to-list 'eglot-server-programs
               '((python-mode python-ts-mode) . ("pylsp")))
  (add-to-list 'eglot-server-programs
               '(c-mode
                 . ("clangd" "--background-index" "--clang-tidy"
                    "--completion-style=detailed"
                    "--header-insertion=iwyu"
                    :initializationOptions (:fallbackFlags ["-std=c23"]))))
  (add-to-list 'eglot-server-programs
               '(c++-mode
                 . ("clangd" "--background-index" "--clang-tidy"
                    "--completion-style=detailed"
                    "--header-insertion=iwyu"
                    :initializationOptions (:fallbackFlags ["-std=c++23"])))))

(setq-default c-basic-offset 4)

(defun my/llvm-compile-file ()
  "Compile the current C or C++ file with Clang and debug symbols."
  (interactive)
  (save-buffer)
  (let* ((source (shell-quote-argument buffer-file-name))
         (output (shell-quote-argument
                  (file-name-sans-extension buffer-file-name)))
         (compiler (if (derived-mode-p 'c++-mode) "clang++" "clang"))
         (standard (if (derived-mode-p 'c++-mode) "c++23" "c23")))
    (compile (format "%s -std=%s -Wall -Wextra -Wpedantic -g %s -o %s"
                     compiler standard source output))))

(defun my/llvm-compile-and-run-file ()
  "Compile and run the current C or C++ file with Clang."
  (interactive)
  (save-buffer)
  (unless buffer-file-name
    (user-error "This buffer is not visiting a file"))
  (let* ((source (shell-quote-argument buffer-file-name))
         (program (file-name-sans-extension buffer-file-name))
         (output (shell-quote-argument program))
         (compiler (if (derived-mode-p 'c++-mode) "clang++" "clang"))
         (standard (if (derived-mode-p 'c++-mode) "c++23" "c23")))
    (compile
     (format "%s -std=%s -Wall -Wextra -Wpedantic -g %s -o %s && %s"
             compiler standard source output output))))

(defun my/clang-format-buffer ()
  "Format the current buffer with clang-format."
  (interactive)
  (unless (executable-find "clang-format")
    (user-error "clang-format is not installed"))
  (let ((point (point)))
    (call-process-region (point-min) (point-max) "clang-format" t t nil
                         "-assume-filename" (or buffer-file-name "input.c"))
    (goto-char (min point (point-max)))))

(defun my/cmake-configure ()
  "Configure the current project in ./build for clangd and Ninja."
  (interactive)
  (let ((default-directory (or (locate-dominating-file default-directory "CMakeLists.txt")
                               default-directory)))
    (compile "cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Debug -DCMAKE_EXPORT_COMPILE_COMMANDS=ON")))

(defun my/cmake-build ()
  "Build the current project's ./build directory."
  (interactive)
  (let ((default-directory (or (locate-dominating-file default-directory "CMakeLists.txt")
                               default-directory)))
    (compile "cmake --build build")))

(defun my/lldb (program)
  "Start LLVM LLDB for PROGRAM in an interactive comint buffer."
  (interactive
   (list (read-file-name "Debug executable: "
                         (or (locate-dominating-file default-directory "CMakeLists.txt")
                             default-directory)
                         nil t)))
  (unless (file-executable-p program)
    (user-error "%s is not an executable file" program))
  (require 'comint)
  (let* ((buffer-name "*lldb*")
         (buffer (get-buffer-create buffer-name)))
    (unless (comint-check-proc buffer)
      (make-comint-in-buffer "lldb" buffer "lldb" nil
                             (expand-file-name program)))
    (pop-to-buffer buffer)))

(with-eval-after-load 'cc-mode
  (define-key c-mode-base-map (kbd "C-c C-f") #'my/clang-format-buffer)
  (define-key c-mode-base-map (kbd "C-c C-k") #'my/llvm-compile-file)
  (define-key c-mode-base-map (kbd "M-r") #'my/llvm-compile-and-run-file)
  (define-key c-mode-base-map (kbd "C-c C-c") #'my/cmake-configure)
  (define-key c-mode-base-map (kbd "C-c C-b") #'my/cmake-build)
  (define-key c-mode-base-map (kbd "C-c C-d") #'my/lldb))

(defun my/python-format-buffer ()
  "Format the current Python buffer with Black."
  (interactive)
  (unless (executable-find "black")
    (user-error "black is not installed"))
  (save-buffer)
  (let ((point (point)))
    (call-process "black" nil "*black*" nil "--quiet" buffer-file-name)
    (revert-buffer t t)
    (goto-char (min point (point-max)))))

(defun my/python-run-file ()
  "Save and run the current Python file in a compilation buffer."
  (interactive)
  (unless buffer-file-name
    (user-error "This buffer is not visiting a file"))
  (save-buffer)
  (let ((default-directory (file-name-directory buffer-file-name)))
    (compile
     (format "%s %s"
             (shell-quote-argument python-shell-interpreter)
             (shell-quote-argument buffer-file-name)))))

(with-eval-after-load 'python
  (define-key python-mode-map (kbd "C-c C-f") #'my/python-format-buffer)
  (define-key python-mode-map (kbd "M-r") #'my/python-run-file)
  (when (boundp 'python-ts-mode-map)
    (define-key python-ts-mode-map (kbd "M-r") #'my/python-run-file)))

;; Minimal Kufic startup dashboard.
(defconst my/dashboard-kufic-image
  (expand-file-name "~/.config/emacs/assets/bismillah-kufic-v2.png"))

(defconst my/dashboard-kufic-ascii
  '("   .........  ...  ...   ...  .........  ...   ...  ..."
    "  =@%%@@%%%%  *%%: =%%= .%%*  *%%%@%%%*  *%%: :%%*  =%%="
    "  =%%#--=%%%  *%%: =%%= .%%*  *%%+-=%%*  +%%. .%%*  =%%="
    "  =%%+   %%%  *%%: =%%= .%%*  *%%: .%%#-:*%%=:=%%#::*%%="
    "  =%%*::=%%%  *%%: =%%= .%%*  *%%: :@%%@@%%%@@@%%%@@%%@="
    "  =@%%@@%%%%  *%%: =%%= .%%*  *%%:  .....*%%-.........."
    "   . ...:%%%  *%%: =%%= .%%*  *%%+----:  +%%.  --:  .--."
    "  :==:  .%%#  +%%: =%%= .%%*  *%%%@@@@#  *@%: :@@#  +@@="
    "  =@@*  .@@%##%%%: =%%= .@@*  *%%: :%%*  +##. :%%*"
    "  =%%+  .+++*+#%%=:*%@= .++=  *%%+-=%%*       :%%*  :==:"
    "  =%%*        +@%%@%%@-       *%%%@%%%*  =**. :%%*  +@@="
    "  =%%*  .%%#            .%%*             *@@: :%%*  =%%="
    "  =%%*   ===  :=--=--=. .%%#========-=:  *%%: :%%*  =%%="
    "  =%%*        *@%%%%%@= .%#%%%%%%%%%%@*  *%%: :%%*  =%%="
    "  =%%*  .%%#  +%%: -%%-            :%%*  *%%. .%%*  =%%="
    "  =%%*  .%%%++#%%*+*%%#++++++++++++*%@*  *%%*+*%@*  =%%="
    "  =%%*  .%%%##%%%###################*#+  *%%#####+  =%%="
    "  =%%+  .%%#  +%%:                       *%%.       +@@="
    "  =@%%###%@#  +@@: -##- .*#+  *##########%@@: .##+"
    "  :++++++++=  -++. =@@= .%@*  =+++++++++++++. :@@*  .--."
    "                   =%%= .%%*                  :%%*  +@@="
    "  -%#%%%%##%%%%#%: =%%= .@@%%%%%%%%%#%+  +%%. :%%*  =%%="
    "  =@%#==+%%#--#%%: =%%-  ----------+%%*  *@%. .%%*  =%%="
    "  =%%+   %%*  +%%- +%%= .          :%%*  *%%: -%%*  =%%="
    "  =%%*  .@@@@@@@%@@@@%@@@@@@@@@@@@@@%@*  *%%%%%@@#  =%%="
    "  =%%+   ::::::--:::--::::--::::::::::.  *%%=--::.  =%%="
    "  =%%*:::::::::  .::   ::   :::::::::::::*%%.  :::::*%%="
    "  =@%%%%%@@@@@@: *@@- =@@= :@@@@@@@@@@@%%%%%: :@@@%%%%@="
    "   :...........  ...   ..   ................   .......:"))

;; Dense conversion made directly from the original square Kufic reference.
(let ((ascii-file (expand-file-name
                   "~/.config/emacs/assets/bismillah-kufic-ascii.txt")))
  (when (file-readable-p ascii-file)
    (setq my/dashboard-kufic-ascii
          (with-temp-buffer
            (insert-file-contents ascii-file)
            (split-string (string-trim-right (buffer-string)) "\n")))))

(defconst my/dashboard-logo-image
  (expand-file-name "~/.config/emacs/assets/shahadah-homebrew.png")
  "Homebrew-green Shahadah displayed on the GUI dashboard.")

(defconst my/dashboard-basmala-image
  (expand-file-name "~/.config/emacs/assets/basmala.webp")
  "Frame-free green Kufic basmala displayed below the dashboard logo.")

(defconst my/dashboard-sword-image
  (expand-file-name "~/.config/emacs/assets/sword-homebrew.png")
  "Homebrew-green sword displayed below the dashboard basmala.")

(defface my/dashboard-logo-face
  '((t (:foreground "#79ff6b" :weight bold
        :family "Terminess Nerd Font Mono")))
  "Face for the square Kufic dashboard mark.")

(defface my/dashboard-accent-face
  '((t (:foreground "#79ff6b" :weight bold)))
  "Face for dashboard commands and section headings.")

(defface my/dashboard-key-face
  '((t (:foreground "#a8ff9f")))
  "Face for dashboard key descriptions.")

(defconst my/dashboard-menu-colors
  ["#397339" "#397339" "#397339" "#397339"
   "#397339" "#397339" "#397339"]
  "Uniform Homebrew green used throughout the dashboard menu.")

(defun my/dashboard-menu-face (level &optional bold)
  "Return the dashboard face at brightness LEVEL.
When BOLD is non-nil, use a bold weight."
  `(:foreground ,(aref my/dashboard-menu-colors level)
    ,@(when bold '(:weight bold))))

(defun my/dashboard-insert-centered (text &optional face)
  "Insert TEXT centered in the current window, optionally using FACE."
  (let ((padding (max 0 (/ (- (window-width) (string-width text)) 2))))
    (insert (make-string padding ?\s))
    (insert (if face (propertize text 'face face) text))
    (insert "\n")))

(defun my/dashboard-insert-logo ()
  "Insert the centered Shahadah image, with ASCII as a terminal fallback."
  (if (and (display-images-p) (file-readable-p my/dashboard-logo-image))
      (let* ((available (max 240 (- (window-body-width nil t) 40)))
             (image (create-image my/dashboard-logo-image nil nil
                                  :width (min 620 available))))
        ;; Center against the window in pixels, independent of font metrics.
        (insert (propertize
                 " " 'display
                 `(space :align-to (- center (0.5 . ,image)))))
        (insert (propertize " " 'display image))
        (insert (propertize "\n" 'rear-nonsticky t)))
    (let* ((width (apply #'max (mapcar #'string-width
                                       my/dashboard-kufic-ascii)))
           (padding (max 0 (/ (- (window-width) width) 2))))
      (dolist (line my/dashboard-kufic-ascii)
        (insert (make-string padding ?\s))
        ;; The artwork consists of bidi-neutral punctuation.  Give every line
        ;; an explicit LTR anchor so Arabic elsewhere in the dashboard cannot
        ;; mirror the sword or reverse the Kufic fallback in terminal frames.
        (insert (propertize (concat "\u200e" line)
                            'face 'my/dashboard-logo-face))
        (insert (make-string (max 0 (- width (string-width line))) ?\s))
        (insert "\n")))))

(defun my/dashboard-insert-basmala ()
  "Insert the centered Kufic basmala, with Arabic text as a fallback."
  (if (and (display-images-p) (file-readable-p my/dashboard-basmala-image))
      (let* ((available (max 240 (- (window-body-width nil t) 80)))
             (art-width (min 600 available))
             (image (create-image my/dashboard-basmala-image nil nil
                                  :width art-width)))
        (insert (propertize
                 " " 'display
                 `(space :align-to (- center (0.5 . ,image)))))
        (insert (propertize " " 'display image))
        (insert (propertize "\n" 'rear-nonsticky t)))
    nil))

(defun my/dashboard-insert-sword ()
  "Insert the centered sword at the same width as the basmala."
  (when (and (display-images-p) (file-readable-p my/dashboard-sword-image))
    (let* ((available (max 240 (- (window-body-width nil t) 80)))
           (art-width (min 600 available))
           (image (create-image my/dashboard-sword-image nil nil
                                :width art-width)))
      (insert (propertize
               " " 'display
               `(space :align-to (- center (0.5 . ,image)))))
      (insert (propertize " " 'display image))
      (insert (propertize "\n" 'rear-nonsticky t)))))

(defconst my/dashboard-width 35)
(defconst my/dashboard-command-label-width 22)
(defconst my/dashboard-command-table-width 35)

(defun my/dashboard-indent ()
  "Insert indentation for the centered dashboard content block."
  (insert (make-string (max 0 (/ (- (window-width) my/dashboard-width) 2)) ?\s)))

(defun my/dashboard-button-command (button)
  "Invoke the command stored on dashboard BUTTON."
  (call-interactively (button-get button 'dashboard-command)))

(defun my/dashboard-button-file (button)
  "Open the file stored on dashboard BUTTON."
  (find-file (button-get button 'dashboard-file)))

(defun my/dashboard-button-project (button)
  "Open the project stored on dashboard BUTTON."
  (project-switch-project (button-get button 'dashboard-project)))

(defun my/dashboard-button-bookmark (button)
  "Jump to the bookmark stored on dashboard BUTTON."
  (bookmark-jump (button-get button 'dashboard-bookmark)))

(defun my/dashboard-insert-command (label keys command level)
  "Insert a dashboard command at green brightness LEVEL."
  (let ((padding (max 0 (/ (- (window-width)
                              my/dashboard-command-table-width)
                           2))))
    (insert (make-string padding ?\s))
    (insert-text-button label
                        'face (my/dashboard-menu-face level t)
                        'follow-link t
                        'dashboard-command command
                        'action #'my/dashboard-button-command)
    (insert (make-string (max 2 (- my/dashboard-command-label-width
                                   (string-width label)))
                         ?\s))
    (insert (propertize keys 'face (my/dashboard-menu-face level)) "\n")))

(defun my/dashboard-insert-section (title items empty-text action property level)
  "Insert section TITLE and ITEMS at green brightness LEVEL."
  (my/dashboard-indent)
  (insert (propertize title 'face (my/dashboard-menu-face level t)) "\n")
  (if items
      (dolist (item (seq-take items 1))
        (my/dashboard-indent)
        (insert "  ")
        (insert-text-button (truncate-string-to-width
                             (car item) (- my/dashboard-width 2) nil nil "…")
                            'face (my/dashboard-menu-face level)
                            'follow-link t
                            property (cdr item)
                            'action action)
        (insert "\n"))
    (my/dashboard-indent)
    (insert (propertize (concat "  " empty-text)
                        'face (my/dashboard-menu-face level))
            "\n"))
  (insert "\n"))

(defun my/dashboard-render ()
  "Render the Kufic startup dashboard in the current buffer."
  (let ((inhibit-read-only t))
    (erase-buffer)
    (insert "\n")
    (my/dashboard-insert-logo)
    (my/dashboard-insert-basmala)
    (my/dashboard-insert-sword)
    (insert "\n\n")
    (my/dashboard-insert-command "Find file" "C-x C-f" #'find-file 6)
    (my/dashboard-insert-command "Open project" "C-x p p" #'project-switch-project 5)
    (my/dashboard-insert-command "File explorer" "C-x d" #'dired 4)
    (my/dashboard-insert-command "Customize Emacs" "M-x customize" #'customize 3)
    (insert "\n")
    (require 'recentf)
    (require 'project)
    (require 'bookmark)
    (bookmark-maybe-load-default-file)
    (my/dashboard-insert-section
     "Recent Files:"
     (mapcar (lambda (file)
               (cons (abbreviate-file-name file) file))
             recentf-list)
     "No recent files" #'my/dashboard-button-file 'dashboard-file 2)
    (my/dashboard-insert-section
     "Projects:"
     (mapcar (lambda (directory)
               (cons (abbreviate-file-name directory) directory))
             (project-known-project-roots))
     "No known projects" #'my/dashboard-button-project 'dashboard-project 1)
    (my/dashboard-insert-section
     "Bookmarks:"
     (mapcar (lambda (bookmark)
               (cons (car bookmark) (car bookmark)))
             bookmark-alist)
     "No bookmarks" #'my/dashboard-button-bookmark 'dashboard-bookmark 0)
    (let ((find-file-button (next-button (point-min))))
      (goto-char (if find-file-button
                     (button-start find-file-button)
                   (point-min))))))

(define-derived-mode my/dashboard-mode special-mode "Dashboard"
  "Major mode for the local Emacs dashboard."
  (setq-local cursor-type 'box)
  (setq-local truncate-lines t)
  (setq-local line-spacing 0)
  (setq-local left-fringe-width 0)
  (setq-local right-fringe-width 0)
  (setq-local word-wrap nil)
  (buffer-face-set '(:background "#000000" :foreground "#79ff6b"))
  (setq-local revert-buffer-function
              (lambda (&rest _ignore) (my/dashboard-render))))

(defun my/dashboard-buffer ()
  "Return the initialized startup dashboard buffer."
  (let ((buffer (get-buffer-create "*dashboard*")))
    (with-current-buffer buffer
      (my/dashboard-mode)
      (my/dashboard-render))
    buffer))

(defvar my/dashboard-resize-timer nil)

(defun my/dashboard-render-frame (frame)
  "Re-render dashboard windows displayed in FRAME."
  (when (frame-live-p frame)
    (dolist (window (window-list frame 'no-minibuffer))
      (when (with-current-buffer (window-buffer window)
              (derived-mode-p 'my/dashboard-mode))
        (with-selected-window window
          (my/dashboard-render))))))

(defun my/dashboard-window-size-changed (frame)
  "Schedule dashboard re-centering after FRAME changes size."
  (when (timerp my/dashboard-resize-timer)
    (cancel-timer my/dashboard-resize-timer))
  (setq my/dashboard-resize-timer
        (run-with-idle-timer 0.08 nil #'my/dashboard-render-frame frame)))

(add-hook 'window-size-change-functions #'my/dashboard-window-size-changed)

(defconst my/tutorial-reading-width 72)

(defun my/tutorial-center-window (window &rest _ignore)
  "Center Emacs' TUTORIAL buffer in WINDOW using balanced margins."
  (when (window-live-p window)
    (with-current-buffer (window-buffer window)
      (if (string-prefix-p "TUTORIAL" (buffer-name))
          (let ((margin (max 0 (/ (- (window-total-width window)
                                      my/tutorial-reading-width)
                                   2))))
            (set-window-margins window margin margin))
        ;; Do not leak tutorial margins into the next buffer in this window.
        (when (let ((margins (window-margins window)))
                (or (car margins) (cdr margins)))
          (set-window-margins window 0 0))))))

(defun my/tutorial-center-frame (frame)
  "Re-center tutorial windows displayed in FRAME after a resize."
  (dolist (window (window-list frame 'no-minibuffer))
    (my/tutorial-center-window window)))

(add-hook 'window-buffer-change-functions #'my/tutorial-center-window)
(add-hook 'window-size-change-functions #'my/tutorial-center-frame)
(advice-add 'help-with-tutorial :after
            (lambda (&rest _ignore)
              (my/tutorial-center-window (selected-window))))

(setq inhibit-startup-screen t
      initial-buffer-choice #'my/dashboard-buffer)

;; Make ordinary GUI selection and clipboard shortcuts work as expected.
;; CUA keeps the usual Emacs bindings unless a region is active, in which case
;; C-c/C-x copy/cut it and C-v pastes from the system clipboard.
(setq select-enable-clipboard t
      select-enable-primary t)
(add-hook 'after-init-hook
          (lambda ()
            (cua-mode 1)
            (delete-selection-mode 1)
            (setq mouse-drag-copy-region t)))

;; This managed home directory contains a read-only, empty .git directory.
;; Do not ask VC to treat HOME itself as a repository; real repositories below
;; it (for example ~/.projects/zigbee) continue to work normally.
(require 'vc-hooks)
(setq vc-ignore-dir-regexp
      (concat "\\(?:" vc-ignore-dir-regexp
              "\\|" "\\`" (regexp-quote (expand-file-name "~")) "/?\\'\\)"))

;; Match the clean, distraction-free frame used by the dashboard reference.
(menu-bar-mode -1)
(when (fboundp 'tool-bar-mode) (tool-bar-mode -1))
(when (fboundp 'scroll-bar-mode) (scroll-bar-mode -1))
(when (fboundp 'tab-bar-mode) (tab-bar-mode -1))
(when (fboundp 'window-divider-mode) (window-divider-mode -1))
(add-to-list 'default-frame-alist '(menu-bar-lines . 0))
(add-to-list 'default-frame-alist '(tool-bar-lines . 0))
(add-to-list 'default-frame-alist '(vertical-scroll-bars . nil))
(add-to-list 'default-frame-alist '(background-color . "#000000"))
(add-to-list 'default-frame-alist '(foreground-color . "#79ff6b"))
(add-to-list 'default-frame-alist '(cursor-color . "#b6ffad"))
(add-to-list 'default-frame-alist '(font . "Terminess Nerd Font Mono-14"))
(add-to-list 'default-frame-alist '(internal-border-width . 0))
(add-to-list 'default-frame-alist '(width . 100))
(add-to-list 'default-frame-alist '(height . 40))
(add-to-list 'initial-frame-alist '(width . 100))
(add-to-list 'initial-frame-alist '(height . 40))
(add-to-list 'initial-frame-alist '(font . "Terminess Nerd Font Mono-14"))

;; Color the frame surfaces that remain visible above/below short buffers.
(set-face-attribute 'default nil :background "#000000" :foreground "#79ff6b")
(set-face-attribute 'fringe nil :background "#000000")
(set-face-attribute 'vertical-border nil :foreground "#000000")
(set-face-attribute 'window-divider nil :foreground "#000000")
(set-face-attribute 'window-divider-first-pixel nil :foreground "#000000")
(set-face-attribute 'window-divider-last-pixel nil :foreground "#000000")

(recentf-mode 1)

;; evil mode

;;;(use-package evil
;;;  :ensure t
;;;:config
;;; (evil-mode 1))

;; auctex

(use-package auctex
	     :ensure nil)
(custom-set-variables
 ;; custom-set-variables was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 '(custom-enabled-themes nil)
 '(package-selected-packages '(slime evil auctex)))
(custom-set-faces
 ;; custom-set-faces was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 )

;; Homebrew: a monochrome phosphor-green terminal theme.
(deftheme homebrew
  "Black glass and green phosphor, inspired by the Homebrew terminal theme.")

(let ((black       "#000000")
      (near-black  "#001400")
      (selection   "#073b07")
      (dim-green   "#397339")
      (soft-green  "#62b862")
      (green       "#79ff6b")
      (bright      "#b6ffad"))
  (custom-theme-set-faces
   'homebrew
   `(default ((t (:family "Terminess Nerd Font Mono" :height 140
                 :background ,black :foreground ,green))))
   `(fixed-pitch ((t (:family "Terminess Nerd Font Mono" :height 1.0
                       :foreground ,green))))
   `(variable-pitch ((t (:family "Terminess Nerd Font Mono" :height 1.0
                          :foreground ,green))))
   `(cursor ((t (:background ,bright))))
   `(fringe ((t (:background ,black :foreground ,dim-green))))
   `(region ((t (:background ,selection :foreground ,bright))))
   `(secondary-selection ((t (:background ,near-black :foreground ,bright))))
   `(highlight ((t (:background ,selection :foreground ,bright))))
   `(hl-line ((t (:background ,near-black))))
   `(shadow ((t (:foreground ,dim-green))))
   `(success ((t (:foreground ,bright :weight bold))))
   `(warning ((t (:foreground ,green :weight bold :underline t))))
   `(error ((t (:foreground ,bright :weight bold :inverse-video t))))
   `(link ((t (:foreground ,bright :underline t))))
   `(link-visited ((t (:foreground ,soft-green :underline t))))
   `(button ((t (:foreground ,bright :underline t))))
   `(minibuffer-prompt ((t (:foreground ,bright :weight bold))))
   `(match ((t (:background ,green :foreground ,black :weight bold))))
   `(isearch ((t (:background ,bright :foreground ,black :weight bold))))
   `(lazy-highlight ((t (:background ,selection :foreground ,bright))))
   `(show-paren-match ((t (:background ,green :foreground ,black :weight bold))))
   `(show-paren-mismatch ((t (:foreground ,bright :inverse-video t))))
   `(line-number ((t (:background ,black :foreground ,dim-green))))
   `(line-number-current-line ((t (:background ,black :foreground ,bright :weight bold))))
   `(mode-line ((t (:background ,dim-green :foreground ,bright :box nil :weight bold))))
   `(mode-line-buffer-id ((t (:foreground ,bright :weight bold))))
   `(mode-line-inactive ((t (:background ,near-black :foreground ,dim-green :box nil))))
   `(header-line ((t (:background ,near-black :foreground ,bright :box nil))))
   `(vertical-border ((t (:foreground ,near-black))))
   `(window-divider ((t (:foreground ,black))))
   `(window-divider-first-pixel ((t (:foreground ,black))))
   `(window-divider-last-pixel ((t (:foreground ,black))))
   `(font-lock-builtin-face ((t (:foreground ,bright))))
   `(font-lock-comment-face ((t (:foreground ,dim-green :slant italic))))
   `(font-lock-comment-delimiter-face ((t (:foreground ,dim-green))))
   `(font-lock-constant-face ((t (:foreground ,soft-green))))
   `(font-lock-doc-face ((t (:foreground ,soft-green :slant italic))))
   `(font-lock-function-name-face ((t (:foreground ,bright :weight bold))))
   `(font-lock-keyword-face ((t (:foreground ,bright :weight bold))))
   `(font-lock-negation-char-face ((t (:foreground ,bright :weight bold))))
   `(font-lock-number-face ((t (:foreground ,soft-green))))
   `(font-lock-preprocessor-face ((t (:foreground ,soft-green))))
   `(font-lock-string-face ((t (:foreground ,soft-green))))
   `(font-lock-type-face ((t (:foreground ,green :weight bold))))
   `(font-lock-variable-name-face ((t (:foreground ,green))))
   `(font-lock-warning-face ((t (:foreground ,bright :weight bold :underline t))))
   `(completions-common-part ((t (:foreground ,bright :weight bold))))
   `(completions-first-difference ((t (:foreground ,soft-green))))
   `(company-tooltip ((t (:background ,near-black :foreground ,green))))
   `(company-tooltip-selection ((t (:background ,selection :foreground ,bright))))
   `(company-tooltip-common ((t (:foreground ,bright :weight bold))))
   `(flymake-error ((t (:underline (:color ,bright :style wave)))))
   `(flymake-warning ((t (:underline (:color ,soft-green :style wave)))))
   `(dired-directory ((t (:foreground ,bright :weight bold))))
   `(dired-symlink ((t (:foreground ,soft-green :slant italic))))
   `(org-level-1 ((t (:foreground ,bright :weight bold :height 1.20))))
   `(org-level-2 ((t (:foreground ,green :weight bold :height 1.10))))
   `(org-level-3 ((t (:foreground ,soft-green :weight bold))))
   `(org-level-4 ((t (:foreground ,green))))
   `(org-document-title ((t (:foreground ,bright :weight bold :height 1.35))))
   `(org-document-info ((t (:foreground ,soft-green))))
   `(org-code ((t (:foreground ,bright))))
   `(org-block ((t (:background ,near-black :foreground ,green :extend t))))
   `(org-block-begin-line ((t (:background ,black :foreground ,dim-green :extend t))))
   `(org-block-end-line ((t (:background ,black :foreground ,dim-green :extend t))))
   `(org-date ((t (:foreground ,soft-green :underline t))))
   `(org-link ((t (:foreground ,bright :underline t))))
   `(org-todo ((t (:foreground ,bright :weight bold))))
   `(org-done ((t (:foreground ,dim-green :weight bold))))
   `(org-tag ((t (:foreground ,soft-green))))
   `(org-agenda-structure ((t (:foreground ,bright :weight bold))))
   `(org-agenda-date ((t (:foreground ,green))))
   `(org-agenda-date-today ((t (:foreground ,bright :weight bold))))
   `(org-agenda-done ((t (:foreground ,dim-green))))
   `(help-key-binding ((t (:background ,near-black :foreground ,bright :box (:line-width 1 :color ,dim-green)))))
   `(tooltip ((t (:background ,near-black :foreground ,bright))))))

(provide-theme 'homebrew)
(enable-theme 'homebrew)

;; Keep the core UI on the Homebrew palette despite earlier direct face settings.
(set-face-attribute 'default nil :foreground "#79ff6b")
(set-face-attribute 'fixed-pitch nil :foreground "#79ff6b")
(set-face-attribute 'variable-pitch nil :foreground "#79ff6b")
(set-face-attribute 'cursor nil :background "#b6ffad")
(set-face-attribute 'mode-line-buffer-id nil
                    :foreground "#b6ffad" :weight 'bold)
(setq-default cursor-type 'box)
(blink-cursor-mode 1)

(defun my/apply-homebrew-frame-colors (&optional frame)
  "Apply Homebrew colors to FRAME, including its native cursor."
  (with-selected-frame (or frame (selected-frame))
    (set-background-color "#000000")
    (set-foreground-color "#79ff6b")
    (set-cursor-color "#b6ffad")))

(my/apply-homebrew-frame-colors)
(add-hook 'after-make-frame-functions #'my/apply-homebrew-frame-colors)

;; Keep terminal buffers within the same green phosphor palette.
(setq ansi-color-names-vector
      ["#000000" "#397339" "#62b862" "#79ff6b"
       "#397339" "#62b862" "#79ff6b" "#b6ffad"])

;;; init.el ends here
