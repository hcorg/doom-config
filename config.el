;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Place your private configuration here! Remember, you do not need to run 'doom
;; sync' after modifying this file!


;; Some functionality uses this to identify you, e.g. GPG configuration, email
;; clients, file templates and snippets. It is optional.
;; (setq user-full-name "John Doe"
;;       user-mail-address "john@doe.com")

;; Doom exposes five (optional) variables for controlling fonts in Doom:
;;
;; - `doom-font' -- the primary font to use
;; - `doom-variable-pitch-font' -- a non-monospace font (where applicable)
;; - `doom-big-font' -- used for `doom-big-font-mode'; use this for
;;   presentations or streaming.
;; - `doom-symbol-font' -- for symbols
;; - `doom-serif-font' -- for the `fixed-pitch-serif' face
;;
;; See 'C-h v doom-font' for documentation and more examples of what they
;; accept. For example:
;;
(setq doom-font (font-spec :family "Source Code Pro" :size 16 ));;:weight 'semi-light))
;;      doom-variable-pitch-font (font-spec :family "Fira Sans" :size 13))
;;
;; If you or Emacs can't find your font, use 'M-x describe-font' to look them
;; up, `M-x eval-region' to execute elisp code, and 'M-x doom/reload-font' to
;; refresh your font settings. If Emacs still can't find your font, it likely
;; wasn't installed correctly. Font issues are rarely Doom issues!

;; There are two ways to load a theme. Both assume the theme is installed and
;; available. You can either set `doom-theme' or manually load a theme with the
;; `load-theme' function. This is the default:
;(setq doom-theme 'doom-tomorrow-night)
(setq doom-theme 'doom-gruvbox-light)
;(setq doom-theme 'doom-one)

;; This determines the style of line numbers in effect. If set to `nil', line
;; numbers are disabled. For relative line numbers, set this to `relative'.
(setq display-line-numbers-type t)

;; If you use `org' and don't want your org files in the default location below,
;; change `org-directory'. It must be set before org loads!
(setq org-directory "~/org/")


;; Whenever you reconfigure a package, make sure to wrap your config in an
;; `with-eval-after-load' block, otherwise Doom's defaults may override your
;; settings. E.g.
;;
;;   (with-eval-after-load 'PACKAGE
;;     (setq x y))
;;
;; The exceptions to this rule:
;;
;;   - Setting file/directory variables (like `org-directory')
;;   - Setting variables which explicitly tell you to set them before their
;;     package is loaded (see 'C-h v VARIABLE' to look them up).
;;   - Setting doom variables (which start with 'doom-' or '+').
;;
;; Here are some additional functions/macros that will help you configure Doom.
;;
;; - `load!' for loading external *.el files relative to this one
;; - `add-load-path!' for adding directories to the `load-path', relative to
;;   this file. Emacs searches the `load-path' when you load packages with
;;   `require' or `use-package'.
;; - `map!' for binding new keys
;;
;; To get information about any of these functions/macros, move the cursor over
;; the highlighted symbol at press 'K' (non-evil users must press 'C-c c k').
;; This will open documentation for it, including demos of how they are used.
;; Alternatively, use `C-h o' to look up a symbol (functions, variables, faces,
;; etc).
;;
;; You can also try 'gd' (or 'C-c c d') to jump to their definition and see how
;; they are implemented.

(global-subword-mode t)

(map!
 "s-c" #'compile
 "s-m" #'magit-status
 "s-f" #'rgrep
 "C-c d" #'duplicate-line
)

(add-function :after after-focus-change-function
  (lambda ()
    (unless (frame-focus-state)
      (save-some-buffers t))))

; https://stackoverflow.com/questions/10946219/emacs-compilation-mode-wont-see-bash-alias
(defadvice compile (around use-bashrc activate)
  "Load .bashrc in any calls to bash (e.g. so we can use aliases)"
  (let ((shell-command-switch "-ic"))
    ad-do-it))

(setq comint-buffer-maximum-size 4000000000)

(add-to-list 'auto-mode-alist '("SConstruct" . python-mode))
(add-to-list 'auto-mode-alist '("SConscript" . python-mode))

(add-to-list 'grep-find-ignored-directories "build")

;;; Typst
(defun my/typst-n7-root ()
  "Directory holding n7-typst/ (the Makefile's TYPST_ROOT), or nil."
  (when-let ((dir (locate-dominating-file default-directory "n7-typst")))
    (expand-file-name dir)))

(defun my/typst-tinymist-contact (_interactive)
  (let ((root (my/typst-n7-root)))
    `("tinymist"
      :initializationOptions
      (:exportPdf "never"
       :formatterMode "typstyle"
       ,@(when root
           `(:rootPath ,root
             :fontPaths [,(expand-file-name "n7-typst/fonts" root)]))))))

(after! eglot
  (add-to-list 'eglot-server-programs
               '((typst-ts-mode :language-id "typst") . my/typst-tinymist-contact)))

;; eglot's didChangeConfiguration otherwise resets tinymist's rootPath/fontPaths
(setq-default eglot-workspace-configuration
              (lambda (server)
                (when (memq 'typst-ts-mode (eglot--major-modes server))
                  (eglot-initialization-options server))))

(add-hook 'typst-ts-mode-local-vars-hook #'lsp! 'append)

;; reload PDFs rebuilt by `make watch`
(add-hook 'pdf-view-mode-hook #'auto-revert-mode)

;; Live preview (browser) via `tinymist preview'; C-c C-l toggles, C-c C-j jumps preview to point
(use-package! typst-preview
  :commands (typst-preview-mode typst-preview-start)
  :init
  (setq typst-preview-ask-if-pin-main nil    ; don't write Local Variables into the source
        typst-preview-invert-colors "never")  ; no dark mode, whatever the browser prefers
  (map! :map typst-ts-mode-map "C-c C-l" #'typst-preview-mode))

(defun my/typst-preview-n7-h ()
  "Give typst-preview the same root and fonts as n7s-typst.mk."
  (when-let ((root (my/typst-n7-root)))
    (setq-local typst-preview-default-dir root
                typst-preview-cmd-options
                (list "--font-path" (expand-file-name "n7-typst/fonts" root)))))
(add-hook 'typst-ts-mode-hook #'my/typst-preview-n7-h)

(defun my/typst-preview-master-h ()
  "Preview the visited file itself unless a file-local master is set."
  (when buffer-file-name
    (setq-local typst-preview--master-file (file-truename buffer-file-name))))
(add-hook 'typst-ts-mode-hook #'my/typst-preview-master-h)
