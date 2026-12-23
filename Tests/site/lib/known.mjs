// When a fault that a test found is the one in a row of known-faults.json: the same test, page, thing and words (the key), at
// one of its widths, in one of its browsers, and of the same size. A pale word that got paler, a picture squeezed further and
// a second fault of the same kind are other faults, and they fail.
export const WITHIN = { FAINT: .06, STRETCHED: 1, TINY: .2 };
export function matches(row, f, engine) {
  if (row.id !== f.id || row.page !== f.page || row.key !== f.key || !row.widths.includes(f.width) || !row.engines.includes(engine)) return false;
  if (f.by === undefined && row.by === undefined) return true;
  if (f.by === undefined || row.by === undefined) return false;
  return Math.abs(f.by - row.by) <= (WITHIN[f.key.split(' ')[0]] ?? 2.5) + 1e-9;
}
