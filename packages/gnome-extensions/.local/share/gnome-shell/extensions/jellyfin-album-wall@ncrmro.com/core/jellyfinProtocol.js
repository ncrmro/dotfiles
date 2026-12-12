// SPDX-License-Identifier: GPL-3.0-or-later
import { trimmedOrNull } from './types.js';
export function normalizeServerUrl(rawUrl) {
    return rawUrl.trim().replace(/\/+$/, '');
}
export function buildJellyfinAuthHeader(apiKey) {
    const token = apiKey.trim().replace(/"/g, '');
    return ('MediaBrowser Client="GnomeJellyfinAlbumWall", Device="GNOME Shell", ' +
        `DeviceId="gnome-jellyfin-album-wall", Version="0.1.0", Token="${token}"`);
}
export function buildAlbumsRequestUrl(params) {
    const base = normalizeServerUrl(params.serverUrl);
    if (!base) {
        throw new Error('Jellyfin server URL is required');
    }
    const userId = params.userId.trim();
    if (!userId) {
        throw new Error('Jellyfin user ID is required');
    }
    const limit = Math.max(1, Math.min(500, Math.floor(params.maxAlbums ?? 120)));
    const query = [
        'IncludeItemTypes=MusicAlbum',
        'Recursive=true',
        'SortBy=Random',
        `Limit=${limit}`,
        'Fields=PrimaryImageAspectRatio,ProductionYear,Artists,AlbumArtist',
        'ImageTypeLimit=1',
        'EnableImageTypes=Primary',
    ];
    const libraryId = params.libraryId?.trim();
    if (libraryId) {
        query.push(`ParentId=${encodeURIComponent(libraryId)}`);
    }
    return `${base}/Users/${encodeURIComponent(userId)}/Items?${query.join('&')}`;
}
export function buildAlbumCoverUrl(serverUrl, albumId, imageTag, maxWidth = 512) {
    const base = normalizeServerUrl(serverUrl);
    if (!base || !albumId || !imageTag) {
        return null;
    }
    const width = Math.max(128, Math.min(1024, Math.floor(maxWidth)));
    return (`${base}/Items/${encodeURIComponent(albumId)}/Images/Primary` +
        `?tag=${encodeURIComponent(imageTag)}&fillWidth=${width}&fillHeight=${width}&quality=90`);
}
function extractAlbumArtist(raw) {
    const artists = Array.isArray(raw.Artists) ? raw.Artists : [];
    return (trimmedOrNull(raw.AlbumArtist) ??
        artists.map(trimmedOrNull).find(Boolean) ??
        'Unknown Artist');
}
function parseJellyfinAlbumItem(raw, serverUrl, maxCoverWidth) {
    const id = trimmedOrNull(raw?.Id);
    if (!id) {
        return null;
    }
    const year = raw.ProductionYear;
    const primaryImageTag = trimmedOrNull(raw.ImageTags?.Primary);
    return {
        id,
        name: trimmedOrNull(raw.Name) ?? 'Unknown Album',
        artist: extractAlbumArtist(raw),
        year: typeof year === 'number' && Number.isFinite(year) ? year : null,
        primaryImageTag,
        coverUrl: buildAlbumCoverUrl(serverUrl, id, primaryImageTag, maxCoverWidth),
        cachedCoverPath: null,
    };
}
export function parseJellyfinAlbumsResponse(payload, serverUrl, maxCoverWidth = 512) {
    if (!Array.isArray(payload?.Items)) {
        return [];
    }
    return payload.Items.flatMap(raw => parseJellyfinAlbumItem(raw, serverUrl, maxCoverWidth) ?? []);
}
export function buildCacheFileName(albumId, imageTag) {
    const safeId = albumId.replace(/[^a-zA-Z0-9_-]/g, '_');
    const safeTag = (imageTag ?? 'primary').replace(/[^a-zA-Z0-9_-]/g, '_').slice(0, 24);
    return `${safeId}-${safeTag}.img`;
}
