// Ubuntu logo at the left of the bar, like the Arch logo on Hyprland.
// Click: GNOME's app launcher. Right-click: power off or restart.
import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GObject from 'gi://GObject';
import St from 'gi://St';

import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as Util from 'resource:///org/gnome/shell/misc/util.js';

function toggleApps() {
    if (!Main.overview.shouldToggleByCornerOrButton())
        return;
    if (Main.overview.visible)
        Main.overview.hide();
    else
        Main.overview.showApps();
}

// Ubuntu's own logo icon, from its default icon theme (yaru-theme-icon)
const LOGO = '/usr/share/icons/Yaru/scalable/places/start-here-symbolic.svg';

const LogoButton = GObject.registerClass(
class LogoButton extends PanelMenu.Button {
    _init() {
        super._init(0.0, 'Apps', true);
        this.add_child(new St.Icon({
            gicon: Gio.icon_new_for_string(LOGO),
            style_class: 'ubuntu-logo',
            y_align: Clutter.ActorAlign.CENTER,
        }));
    }

    vfunc_event(event) {
        const type = event.type();
        if (type === Clutter.EventType.BUTTON_RELEASE &&
            event.get_button() === Clutter.BUTTON_SECONDARY)
            Util.spawn(['gnome-session-quit', '--power-off']);
        else if (type === Clutter.EventType.BUTTON_RELEASE ||
            type === Clutter.EventType.TOUCH_END)
            toggleApps();
        return Clutter.EVENT_PROPAGATE;
    }

    vfunc_key_release_event(event) {
        const key = event.get_key_symbol();
        if (key !== Clutter.KEY_Return && key !== Clutter.KEY_space)
            return Clutter.EVENT_PROPAGATE;
        toggleApps();
        return Clutter.EVENT_STOP;
    }
});

export default class UbuntuLogoExtension extends Extension {
    enable() {
        this._button = new LogoButton();
        Main.panel.addToStatusArea(this.uuid, this._button, 0, 'left');
    }

    disable() {
        this._button?.destroy();
        this._button = null;
    }
}
