// SPDX-License-Identifier: GPL-3.0-or-later
import Adw from 'gi://Adw';
import Gio from 'gi://Gio';
import Gtk from 'gi://Gtk';
import { ExtensionPreferences } from 'resource:///org/gnome/Shell/Extensions/js/extensions/prefs.js';
const GELLY_MODES = ['native', 'flatpak', 'custom'];
const GELLY_MODE_LABELS = [
    'Native binary (gelly --play-album=...)',
    'Flatpak (flatpak run io.m51.Gelly --play-album=...)',
    'Custom command template',
];
function bindRow(group, settings, key, row, prop) {
    settings.bind(key, row, prop, Gio.SettingsBindFlags.DEFAULT);
    group.add(row);
}
function addEntryRow(group, settings, key, title, password = false) {
    const RowClass = password ? Adw.PasswordEntryRow : Adw.EntryRow;
    bindRow(group, settings, key, new RowClass({ title }), 'text');
}
function addSwitchRow(group, settings, key, title, subtitle) {
    bindRow(group, settings, key, new Adw.SwitchRow({ title, subtitle }), 'active');
}
function addSpinRow(group, settings, key, opts) {
    const row = new Adw.SpinRow({
        title: opts.title,
        subtitle: opts.subtitle,
        digits: opts.digits ?? 0,
        adjustment: new Gtk.Adjustment({
            lower: opts.lower,
            upper: opts.upper,
            step_increment: opts.step,
            page_increment: opts.page ?? opts.step,
            value: opts.digits ? settings.get_double(key) : settings.get_int(key),
        }),
    });
    bindRow(group, settings, key, row, 'value');
}
function buildJellyfinGroup(settings) {
    const group = new Adw.PreferencesGroup({
        title: 'Jellyfin Server',
        description: 'Configure your Jellyfin server connection while unlocked. Cached covers are shared with the lock screen.',
    });
    addEntryRow(group, settings, 'server-url', 'Server URL');
    addEntryRow(group, settings, 'user-id', 'User ID');
    addEntryRow(group, settings, 'api-key', 'API Key', true);
    addEntryRow(group, settings, 'library-id', 'Music Library ID (Optional)');
    addSpinRow(group, settings, 'max-albums', {
        title: 'Catalog Cache Size',
        subtitle: 'Number of random albums to fetch from Jellyfin',
        lower: 12,
        upper: 500,
        step: 12,
        page: 24,
    });
    return group;
}
function buildPlaybackGroup(settings) {
    const group = new Adw.PreferencesGroup({
        title: 'Gelly Playback & MPRIS',
        description: 'Keep Gelly running and signed into Jellyfin so --play-album starts playback without raising the window.',
    });
    const modeRow = new Adw.ComboRow({
        title: 'Gelly Launch Mode',
        model: Gtk.StringList.new(GELLY_MODE_LABELS),
    });
    modeRow.set_selected(Math.max(0, GELLY_MODES.indexOf(settings.get_string('gelly-mode'))));
    modeRow.connect('notify::selected', () => {
        settings.set_string('gelly-mode', GELLY_MODES[modeRow.selected] ?? 'native');
    });
    group.add(modeRow);
    addEntryRow(group, settings, 'flatpak-app-id', 'Flatpak Application ID');
    addEntryRow(group, settings, 'gelly-custom-command', 'Custom Command Template');
    addEntryRow(group, settings, 'mpris-player-filter', 'Preferred MPRIS Player Filter');
    return group;
}
function buildLayoutGroup(settings) {
    const group = new Adw.PreferencesGroup({
        title: 'Album Wall & Surfaces',
        description: 'Control where the interactive album grid appears and how tiles rotate.',
    });
    addSwitchRow(group, settings, 'enable-desktop-wall', 'Desktop Album Wall', 'Show clickable album covers above the wallpaper and below windows');
    addSwitchRow(group, settings, 'enable-lock-screen-wall', 'Lock-Screen Album Wall', 'Show clickable album covers in unlock-dialog mode while locked');
    addSwitchRow(group, settings, 'show-now-playing-bar-on-lock-screen', 'Lock-Screen Transport Bar', 'Display MPRIS track metadata and Previous / Play-Pause / Next controls');
    addSpinRow(group, settings, 'columns', {
        title: 'Columns (0 = Auto-fill)',
        subtitle: 'Set to 0 to seamlessly fill the monitor width with square tiles',
        lower: 0,
        upper: 16,
        step: 1,
    });
    addSpinRow(group, settings, 'rows', { title: 'Rows', lower: 2, upper: 10, step: 1 });
    addSpinRow(group, settings, 'tile-gap-px', {
        title: 'Tile Gap (px)',
        lower: 0,
        upper: 64,
        step: 2,
    });
    addSpinRow(group, settings, 'wall-opacity', {
        title: 'Wall Opacity',
        lower: 0.2,
        upper: 1.0,
        step: 0.05,
        digits: 2,
    });
    addSpinRow(group, settings, 'rotation-interval-sec', {
        title: 'Rotation Interval (seconds)',
        lower: 1,
        upper: 300,
        step: 1,
    });
    addSpinRow(group, settings, 'crossfade-duration-ms', {
        title: 'Transition Duration (ms)',
        lower: 0,
        upper: 3000,
        step: 50,
    });
    return group;
}
export default class JellyfinAlbumWallPreferences extends ExtensionPreferences {
    async fillPreferencesWindow(window) {
        const settings = this.getSettings();
        window.set_default_size(640, 720);
        const page = new Adw.PreferencesPage({
            title: 'Jellyfin Album Wall',
            icon_name: 'folder-music-symbolic',
        });
        page.add(buildJellyfinGroup(settings));
        page.add(buildPlaybackGroup(settings));
        page.add(buildLayoutGroup(settings));
        window.add(page);
    }
}
