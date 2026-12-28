// No popup at the bottom of the screen when switching workspaces with the
// keyboard. Space Bar's numbers in the bar already show where you are.
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import {WorkspaceSwitcherPopup} from 'resource:///org/gnome/shell/ui/workspaceSwitcherPopup.js';

export default class NoWorkspacePopup extends Extension {
    enable() {
        this._display = WorkspaceSwitcherPopup.prototype.display;
        // GNOME pauses its workspace bookkeeping until the popup is gone, so it
        // is removed at once rather than only kept hidden
        WorkspaceSwitcherPopup.prototype.display = function () {
            this.destroy();
        };
    }

    disable() {
        WorkspaceSwitcherPopup.prototype.display = this._display;
        this._display = null;
    }
}
