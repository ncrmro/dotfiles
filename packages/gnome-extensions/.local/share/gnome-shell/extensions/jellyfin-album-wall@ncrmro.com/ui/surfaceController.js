// SPDX-License-Identifier: GPL-3.0-or-later
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import { AlbumWall } from './albumWall.js';
/** Mounts one album wall per monitor on the desktop or lock screen and fans out state. */
export class SurfaceController {
    _config;
    _callbacks;
    _catalog = [];
    _playback = null;
    _mode = 'desktop';
    _walls = [];
    _monitorsChangedId;
    constructor(config, callbacks) {
        this._config = config;
        this._callbacks = callbacks;
        this._monitorsChangedId = Main.layoutManager.connect('monitors-changed', () => this.syncMode(this._mode));
    }
    syncMode(mode) {
        this._mode = mode;
        this._clearWalls();
        const isLock = mode === 'unlock-dialog';
        if (!(isLock ? this._config.enableLockScreenWall : this._config.enableDesktopWall)) {
            return;
        }
        const container = isLock
            ? (Main.screenShield?._lockDialogGroup ?? Main.layoutManager.screenShieldGroup)
            : Main.layoutManager._backgroundGroup;
        if (!container) {
            console.warn(`[jellyfin-album-wall] ${mode} wall container unavailable`);
            return;
        }
        for (const monitor of Main.layoutManager.monitors) {
            const wall = new AlbumWall(mode, monitor.width, monitor.height, this._config, this._callbacks);
            wall.set_position(monitor.x, monitor.y);
            if (isLock) {
                // Index 0 keeps GNOME's unlock dialog auth controls above the wall.
                container.insert_child_at_index(wall, 0);
            }
            else {
                container.add_child(wall);
            }
            this._walls.push(wall);
        }
        // An empty catalog would show the "configure" pill while the first fetch is pending.
        if (this._catalog.length > 0) {
            this.setCatalog(this._catalog);
        }
        if (this._playback) {
            this.setPlayingState(...this._playback);
        }
    }
    updateConfig(config) {
        this._config = config;
        this.syncMode(this._mode);
    }
    setCatalog(albums) {
        this._catalog = albums;
        for (const wall of this._walls) {
            wall.setCatalog(albums);
        }
    }
    setPlayingState(playback, playingAlbumId) {
        this._playback = [playback, playingAlbumId];
        for (const wall of this._walls) {
            wall.setPlayingState(playback, playingAlbumId);
        }
    }
    destroy() {
        if (this._monitorsChangedId) {
            Main.layoutManager.disconnect(this._monitorsChangedId);
            this._monitorsChangedId = 0;
        }
        this._clearWalls();
    }
    _clearWalls() {
        for (const wall of this._walls) {
            wall.destroy();
        }
        this._walls = [];
    }
}
