// SPDX-License-Identifier: GPL-3.0-or-later
const clampInt = (value, min, max) => Math.max(min, Math.min(max, Math.floor(value)));
/**
 * Computes a full-bleed Apple iTunes Artwork style square mosaic.
 *
 * When `requestedColumns <= 0` (the default), tile size is derived from `requestedRows`
 * and enough columns are generated to cover 100% of the monitor width edge-to-edge
 * (centered, bleeding slightly past the edges when the aspect ratio isn't an exact multiple).
 */
export function computeGridGeometry(bounds, requestedColumns, requestedRows, requestedGap) {
    const rows = clampInt(requestedRows, 1, 10);
    const gap = clampInt(requestedGap, 0, 64);
    const availW = Math.max(64, bounds.width);
    const availH = Math.max(64, bounds.height);
    const fitRows = Math.ceil((availH - gap * (rows - 1)) / rows);
    let columns;
    let tileSize;
    if (requestedColumns <= 0) {
        // Row-driven full-bleed mosaic (Apple iTunes Artwork default)
        tileSize = Math.max(48, fitRows);
        columns = Math.max(1, Math.ceil((availW + gap) / (tileSize + gap)));
    }
    else {
        columns = clampInt(requestedColumns, 1, 16);
        const fitColumns = Math.ceil((availW - gap * (columns - 1)) / columns);
        tileSize = Math.max(48, fitColumns, fitRows);
    }
    const totalWidth = tileSize * columns + gap * (columns - 1);
    const totalHeight = tileSize * rows + gap * (rows - 1);
    return {
        columns,
        rows,
        tileSize,
        gap,
        originX: Math.floor((bounds.width - totalWidth) / 2),
        originY: Math.floor((availH - totalHeight) / 2),
        totalWidth,
        totalHeight,
    };
}
const pick = (items, rng) => items[Math.floor(rng() * items.length)];
export function shuffleCopy(items, rng = Math.random) {
    const copy = [...items];
    for (let i = copy.length - 1; i > 0; i--) {
        const j = Math.floor(rng() * (i + 1));
        [copy[i], copy[j]] = [copy[j], copy[i]];
    }
    return copy;
}
export function pickInitialTileAlbums(catalog, slotCount, rng = Math.random) {
    if (catalog.length === 0 || slotCount <= 0) {
        return [];
    }
    const shuffled = shuffleCopy(catalog, rng);
    return Array.from({ length: slotCount }, (_, i) => shuffled[i % shuffled.length]);
}
/** Picks an unhovered, non-playing slot and an album for it, preferring off-screen albums. */
export function pickNextTileRotation(catalog, currentSlots, hoveredSlots, playingAlbumId, rng = Math.random) {
    if (catalog.length <= 1) {
        return null;
    }
    const eligibleSlots = currentSlots.flatMap((album, i) => hoveredSlots.has(i) || (playingAlbumId && album?.id === playingAlbumId) ? [] : [i]);
    const slotIndex = pick(eligibleSlots, rng);
    if (slotIndex === undefined) {
        return null;
    }
    const visibleIds = new Set(currentSlots.map(album => album?.id));
    const offscreen = catalog.filter(album => !visibleIds.has(album.id));
    const currentId = currentSlots[slotIndex]?.id;
    const pool = offscreen.length > 0 ? offscreen : catalog.filter(a => a.id !== currentId);
    const nextAlbum = pick(pool, rng);
    return nextAlbum ? { slotIndex, nextAlbum } : null;
}
