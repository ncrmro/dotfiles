// SPDX-License-Identifier: GPL-3.0-or-later
export const DEFAULT_GELLY_FLATPAK_ID = 'io.m51.Gelly';
export function sanitizeAlbumId(albumId) {
    const trimmed = albumId.trim();
    if (!trimmed) {
        throw new Error('Album ID cannot be empty');
    }
    if (/[\s\0]/.test(trimmed)) {
        throw new Error(`Invalid album ID: ${albumId}`);
    }
    return trimmed;
}
export function buildGellyPlayAlbumArgv(albumId, config) {
    const cleanId = sanitizeAlbumId(albumId);
    const playArg = `--play-album=${cleanId}`;
    if (config.gellyMode === 'flatpak') {
        const appId = config.flatpakAppId?.trim() || DEFAULT_GELLY_FLATPAK_ID;
        return ['flatpak', 'run', appId, playArg];
    }
    const template = config.gellyMode === 'custom' ? config.gellyCustomCommand?.trim() : '';
    if (!template) {
        return ['gelly', playArg];
    }
    const tokens = template.split(/\s+/);
    if (!template.includes('{albumId}')) {
        return [...tokens, playArg];
    }
    return tokens.map(token => token.replaceAll('{albumId}', cleanId));
}
