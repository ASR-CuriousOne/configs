// ds:generated — DO NOT EDIT. Source: ~/.config/design-system/templates/zen-user.js
// Palette: {{ meta.name }}. Zen/Firefox settings, read at every Zen start (so
// these win over the same options changed in Settings). hooks/zen.py copies
// this into the profile.

// load userChrome.css / userContent.css (the generated interface theme)
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);

// Zen's own appearance options
user_pref("zen.theme.accent-color", "{{ color.accent }}");
user_pref("zen.theme.border-radius", {{ shape.radius_lg }});
user_pref("zen.theme.content-element-separation", {{ space.sm }});
user_pref("zen.theme.essentials-favicon-bg", false);   // no favicon glow on pinned tiles

// dark everywhere: browser UI, and sites that ship a dark mode use it
user_pref("layout.css.prefers-color-scheme.content-override", 0);
user_pref("browser.theme.content-theme", 0);
user_pref("browser.theme.toolbar-theme", 0);
user_pref("ui.systemUsesDarkTheme", 1);
