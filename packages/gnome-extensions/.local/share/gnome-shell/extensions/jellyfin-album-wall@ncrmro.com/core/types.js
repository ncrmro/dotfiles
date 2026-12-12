// SPDX-License-Identifier: GPL-3.0-or-later
/** Returns the trimmed string, or null when the value is not a non-empty string. */
export function trimmedOrNull(value) {
    return typeof value === 'string' && value.trim() ? value.trim() : null;
}
