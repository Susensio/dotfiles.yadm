/* GTK4/libadwaita follows the theme; ~/.config/gtk-4.0/gtk.css links here (docs/adr/0145). */

@define-color window_bg_color {{ background }};
@define-color window_fg_color {{ foreground }};
@define-color view_bg_color {{ dark_background }};
@define-color view_fg_color {{ foreground }};

@define-color headerbar_bg_color {{ background }};
@define-color headerbar_fg_color {{ foreground }};
@define-color headerbar_border_color {{ mix background foreground 16% }};
@define-color headerbar_backdrop_color @window_bg_color;
@define-color headerbar_shade_color rgba(0, 0, 0, 0.36);

@define-color sidebar_bg_color {{ dark_background }};
@define-color sidebar_fg_color {{ foreground }};
@define-color sidebar_backdrop_color @window_bg_color;
@define-color sidebar_shade_color rgba(0, 0, 0, 0.36);

@define-color card_bg_color {{ lighter_background }};
@define-color card_fg_color {{ foreground }};
@define-color card_shade_color rgba(0, 0, 0, 0.36);
@define-color popover_bg_color {{ lighter_background }};
@define-color popover_fg_color {{ foreground }};

/* selection is the theme's own selection colour; the accent stays for focus
   rings, checks and links */
@define-color accent_bg_color {{ selection }};
@define-color accent_fg_color {{ foreground }};
@define-color accent_color {{ accent }};

@define-color destructive_bg_color {{ red }};
@define-color destructive_fg_color {{ foreground }};
@define-color destructive_color {{ bright_red }};
@define-color success_bg_color {{ green }};
@define-color success_fg_color {{ darker_background }};
@define-color success_color {{ bright_green }};
@define-color warning_bg_color {{ yellow }};
@define-color warning_fg_color {{ darker_background }};
@define-color warning_color {{ bright_yellow }};
@define-color error_bg_color {{ red }};
@define-color error_fg_color {{ foreground }};
@define-color error_color {{ bright_red }};

@define-color shade_color rgba(0, 0, 0, 0.36);
@define-color scrollbar_outline_color rgba(0, 0, 0, 0.5);

/* The headerbar merges into the window. */
headerbar, .titlebar {
  background-color: {{ background }};
  box-shadow: none;
  border-bottom: 1px solid {{ mix background foreground 8% }};
}

/* Hyprland's decoration:rounding inside; the compositor rounds the frame itself. */
* { border-radius: 5px; }
window.csd { border-radius: 0; }

/* The shell's hover state, drawn inset so no layout moves. */
headerbar button:hover {
  background-color: {{ mix background foreground 8% }};
  box-shadow: inset 0 0 0 1px {{ mix background foreground 25% }};
}

/* The alias `omarchy font set` writes. */
* { font-family: monospace; }
