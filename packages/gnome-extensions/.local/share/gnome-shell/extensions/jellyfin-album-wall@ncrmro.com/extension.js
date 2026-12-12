// SPDX-License-Identifier: GPL-3.0-or-later
import GLib from 'gi://GLib';
import { Extension } from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import { readExtensionConfig } from './core/config.js';
import { findMatchingPlayingAlbumId } from './core/mprisParser.js';
import { playAlbumWithGelly } from './services/gellyLauncher.js';
import { isJellyfinConfigured, JellyfinClient } from './services/jellyfinClient.js';
import { MprisController } from './services/mprisController.js';
import { SurfaceController } from './ui/surfaceController.js';
/** Settings whose change requires refetching the Jellyfin catalog. */
const CATALOG_KEYS = ['serverUrl', 'apiKey', 'userId', 'libraryId', 'maxAlbums'];
export default class JellyfinAlbumWallExtension extends Extension {
    _settings = null;
    _settingsChangedId = 0;
    _sessionModeSignalId = 0;
    _devOverviewTimeoutId = 0;
    _config = null;
    _jellyfin = null;
    _mpris = null;
    _surfaces = null;
    _catalog = [];
    _lastRequestedAlbumId = null;
    enable() {
        this._settings = this.getSettings();
        this._config = readExtensionConfig(this._settings);
        this._jellyfin = new JellyfinClient();
        this._mpris = new MprisController(this._config.mprisPlayerFilter, state => this._onPlaybackStateChanged(state));
        this._surfaces = new SurfaceController(this._config, {
            onSelectAlbum: album => this._playAlbum(album),
            onRequestCover: album => this._jellyfin && this._config
                ? this._jellyfin.ensureCoverCached(album, this._config)
                : Promise.resolve(null),
            onPlayPause: () => this._mpris?.playPause(),
            onPrevious: () => this._mpris?.previous(),
            onNext: () => this._mpris?.next(),
        });
        this._settingsChangedId = this._settings.connect('changed', () => this._onSettingsChanged());
        this._sessionModeSignalId = Main.sessionMode.connect('updated', () => this._syncSessionMode());
        // Show the cached catalog immediately (instant lock-screen wall before the network).
        this._catalog = this._jellyfin.loadCachedCatalog();
        if (this._catalog.length > 0) {
            this._surfaces.setCatalog(this._catalog);
        }
        this._syncSessionMode();
        void this._refreshCatalog();
        this._maybeHideDevOverview();
    }
    /**
     * This extension declares the `unlock-dialog` session mode so the clickable
     * Jellyfin album wall and MPRIS transport controls remain usable while the
     * user's session is locked. On disable(), all actors, timers, D-Bus watchers,
     * Soup sessions, and signals are torn down completely.
     */
    disable() {
        if (this._devOverviewTimeoutId) {
            GLib.Source.remove(this._devOverviewTimeoutId);
            this._devOverviewTimeoutId = 0;
        }
        if (this._sessionModeSignalId) {
            Main.sessionMode.disconnect(this._sessionModeSignalId);
            this._sessionModeSignalId = 0;
        }
        if (this._settings && this._settingsChangedId) {
            this._settings.disconnect(this._settingsChangedId);
            this._settingsChangedId = 0;
        }
        this._surfaces?.destroy();
        this._surfaces = null;
        this._mpris?.destroy();
        this._mpris = null;
        this._jellyfin?.destroy();
        this._jellyfin = null;
        this._settings = null;
        this._config = null;
        this._catalog = [];
        this._lastRequestedAlbumId = null;
    }
    _syncSessionMode() {
        this._surfaces?.syncMode(Main.sessionMode.currentMode === 'unlock-dialog' ? 'unlock-dialog' : 'desktop');
    }
    _onSettingsChanged() {
        if (!this._settings) {
            return;
        }
        const prev = this._config;
        const next = readExtensionConfig(this._settings);
        this._config = next;
        this._mpris?.setPlayerFilter(next.mprisPlayerFilter);
        this._surfaces?.updateConfig(next);
        if (!prev || CATALOG_KEYS.some(key => prev[key] !== next[key])) {
            void this._refreshCatalog();
        }
    }
    async _refreshCatalog() {
        if (!this._jellyfin || !this._config) {
            return;
        }
        if (!isJellyfinConfigured(this._config)) {
            if (this._catalog.length === 0) {
                this._surfaces?.setCatalog([]);
            }
            return;
        }
        try {
            const albums = await this._jellyfin.fetchAlbums(this._config);
            if (!this._surfaces) {
                return;
            }
            this._catalog = albums;
            this._surfaces.setCatalog(albums);
            if (this._mpris) {
                this._onPlaybackStateChanged(this._mpris.state);
            }
        }
        catch (err) {
            console.warn(`[jellyfin-album-wall] Failed to refresh Jellyfin catalog: ${err}`);
        }
    }
    _playAlbum(album) {
        if (!this._config) {
            return;
        }
        this._lastRequestedAlbumId = album.id;
        if (this._mpris) {
            this._surfaces?.setPlayingState(this._mpris.state, album.id);
        }
        void playAlbumWithGelly(album.id, this._config).catch(err => {
            console.warn(`[jellyfin-album-wall] Failed to start album "${album.name}": ${err}`);
        });
    }
    _onPlaybackStateChanged(state) {
        const matchedId = findMatchingPlayingAlbumId(state, this._catalog, this._lastRequestedAlbumId);
        if (state.status === 'Stopped') {
            this._lastRequestedAlbumId = null;
        }
        this._surfaces?.setPlayingState(state, matchedId);
    }
    /** `pnpm dev` sets JAW_DEV_HIDE_OVERVIEW=1 so the nested shell starts on the desktop wall. */
    _maybeHideDevOverview() {
        if (GLib.getenv('JAW_DEV_HIDE_OVERVIEW') !== '1') {
            return;
        }
        this._devOverviewTimeoutId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 1800, () => {
            this._devOverviewTimeoutId = 0;
            if (Main.overview.visible) {
                Main.overview.hide();
            }
            return GLib.SOURCE_REMOVE;
        });
    }
}
