// SPDX-License-Identifier: GPL-3.0-or-later
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import { EMPTY_PLAYBACK_STATE, MPRIS_BUS_PREFIX, parseMprisMetadata, selectPreferredMprisBus, } from '../core/mprisParser.js';
const MPRIS_OBJECT_PATH = '/org/mpris/MediaPlayer2';
const DBUS_NAME = 'org.freedesktop.DBus';
const DBUS_PATH = '/org/freedesktop/DBus';
const MprisPlayerProxy = Gio.DBusProxy.makeProxyWrapper(`
<node>
  <interface name="org.mpris.MediaPlayer2.Player">
    <method name="Next"/>
    <method name="Previous"/>
    <method name="PlayPause"/>
    <property name="PlaybackStatus" type="s" access="read"/>
    <property name="Metadata" type="a{sv}" access="read"/>
  </interface>
</node>`);
function unpackMetadata(raw) {
    const unpacked = {};
    for (const [key, variant] of Object.entries(raw ?? {})) {
        try {
            unpacked[key] = variant instanceof GLib.Variant ? variant.deepUnpack() : variant;
        }
        catch {
            // Ignore malformed metadata values from third-party players
        }
    }
    return unpacked;
}
/** Watches session-bus MPRIS players, follows the preferred one and reports its state. */
export class MprisController {
    _playerFilter;
    _listener;
    _knownBuses = new Set();
    _activeBusName = null;
    _proxy = null;
    _proxyPropsSignalId = 0;
    _nameOwnerSignalId = 0;
    _state = EMPTY_PLAYBACK_STATE;
    _destroyed = false;
    constructor(playerFilter, listener) {
        this._playerFilter = playerFilter;
        this._listener = listener;
        this._startWatching();
    }
    get state() {
        return this._state;
    }
    setPlayerFilter(playerFilter) {
        if (this._playerFilter !== playerFilter) {
            this._playerFilter = playerFilter;
            this._reselectPlayer();
        }
    }
    playPause() {
        this._call('PlayPause');
    }
    next() {
        this._call('Next');
    }
    previous() {
        this._call('Previous');
    }
    destroy() {
        this._destroyed = true;
        this._detachProxy();
        if (this._nameOwnerSignalId) {
            Gio.DBus.session.signal_unsubscribe(this._nameOwnerSignalId);
            this._nameOwnerSignalId = 0;
        }
        this._knownBuses.clear();
        this._activeBusName = null;
    }
    _call(method) {
        this._proxy?.[`${method}Remote`]((_res, err) => {
            if (err) {
                console.warn(`[jellyfin-album-wall] MPRIS ${method} failed: ${err}`);
            }
        });
    }
    _trackBus(name, present) {
        if (!name.startsWith(MPRIS_BUS_PREFIX)) {
            return;
        }
        if (present) {
            this._knownBuses.add(name);
        }
        else {
            this._knownBuses.delete(name);
        }
    }
    _startWatching() {
        const bus = Gio.DBus.session;
        this._nameOwnerSignalId = bus.signal_subscribe(DBUS_NAME, DBUS_NAME, 'NameOwnerChanged', DBUS_PATH, null, Gio.DBusSignalFlags.NONE, (_conn, _sender, _path, _iface, _signal, params) => {
            const [name, , newOwner] = params.deepUnpack();
            if (!this._destroyed && name.startsWith(MPRIS_BUS_PREFIX)) {
                this._trackBus(name, Boolean(newOwner));
                this._reselectPlayer();
            }
        });
        bus.call(DBUS_NAME, DBUS_PATH, DBUS_NAME, 'ListNames', null, new GLib.VariantType('(as)'), Gio.DBusCallFlags.NONE, -1, null, (_conn, res) => {
            if (this._destroyed) {
                return;
            }
            try {
                const [names] = bus.call_finish(res).deepUnpack();
                for (const name of names) {
                    this._trackBus(name, true);
                }
                this._reselectPlayer();
            }
            catch (err) {
                console.warn(`[jellyfin-album-wall] Failed to list D-Bus names: ${err}`);
            }
        });
    }
    _reselectPlayer() {
        const preferred = selectPreferredMprisBus([...this._knownBuses], this._playerFilter);
        if (preferred === this._activeBusName) {
            return;
        }
        this._detachProxy();
        this._activeBusName = preferred;
        if (!preferred) {
            this._updateState(EMPTY_PLAYBACK_STATE);
            return;
        }
        try {
            MprisPlayerProxy(Gio.DBus.session, preferred, MPRIS_OBJECT_PATH, (proxy, err) => {
                if (this._destroyed || this._activeBusName !== preferred) {
                    return;
                }
                if (err || !proxy) {
                    console.warn(`[jellyfin-album-wall] Failed to attach MPRIS proxy ${preferred}: ${err}`);
                    return;
                }
                this._proxy = proxy;
                this._proxyPropsSignalId = proxy.connect('g-properties-changed', () => this._syncFromProxy());
                this._syncFromProxy();
            }, null, Gio.DBusProxyFlags.NONE);
        }
        catch (err) {
            console.warn(`[jellyfin-album-wall] Could not create MPRIS proxy for ${preferred}: ${err}`);
        }
    }
    _syncFromProxy() {
        if (!this._proxy || !this._activeBusName) {
            this._updateState(EMPTY_PLAYBACK_STATE);
            return;
        }
        this._updateState(parseMprisMetadata(this._activeBusName, this._proxy.PlaybackStatus, unpackMetadata(this._proxy.Metadata)));
    }
    _updateState(nextState) {
        this._state = nextState;
        this._listener(nextState);
    }
    _detachProxy() {
        if (this._proxy && this._proxyPropsSignalId) {
            this._proxy.disconnect(this._proxyPropsSignalId);
        }
        this._proxyPropsSignalId = 0;
        this._proxy = null;
    }
}
