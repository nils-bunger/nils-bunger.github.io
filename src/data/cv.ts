// Loads cv.yaml and lays the periods out on a calendar, to scale.
import fs from 'node:fs';
import { load, JSON_SCHEMA } from 'js-yaml';

export interface Period {
  title: string; org: string; short: string; points: string[];
  id: string; dates: string;
  kind: 'work' | 'side' | 'education';
  a: number; b: number;          // where the bar ends and starts, 0 (now) to 1 (oldest)
  mid: number;                   // where its label goes
  parts: Part[];
  exact: boolean;                // false when only years are known
}

// A smaller period inside another one. It belongs to the point that names it.
export interface Part {
  id: string; short: string; kind: string; dates: string; point: number;
  from: number; size: number;    // on the bar it sits in, 0 to 1
  a: number; b: number;          // on the whole timeline
  mid: number;                   // where its label goes
}

const cv = load(fs.readFileSync('src/data/cv.yaml', 'utf8'), { schema: JSON_SCHEMA }) as any;
const names = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const today = new Date();
export const now = today.getFullYear() * 12 + today.getMonth() + 1;

// Months since year 0. A bare year is drawn from the middle of that year.
function month(v: any, end: boolean): number {
  if (end && v === 'present') return now;
  const m = /^(\d{4})(?:-(\d{2}))?$/.exec(String(v));
  if (!m || Number(m[2] ?? 1) < 1 || Number(m[2] ?? 1) > 12) throw new Error(`cv.yaml: "${v}" is not a year, a year-month or present`);
  return Number(m[1]) * 12 + (m[2] ? Number(m[2]) - 1 + (end ? 1 : 0) : 6);
}
const say = (v: any) => {
  const [y, m] = String(v).split('-');
  return v === 'present' ? 'now' : m ? `${names[Number(m) - 1]} ${y}` : y;
};

const all = [...(cv.work ?? []), ...(cv.education ?? [])];
export const oldest = Math.min(...all.map((e) => month(e.start, false)));
export const at = (m: number) => (now - m) / (now - oldest);

function read(list: any[] | undefined, prefix: string): Period[] {
  return (list ?? []).map((e, i) => {
    const from = month(e.start, false), to = month(e.end, true);
    if (to <= from) throw new Error(`cv.yaml: "${e.title}" ends before it starts`);
    return {
      ...e, id: `${prefix}-${i + 1}`,
      parts: (e.parts ?? []).map((q: any, n: number) => {
        const a = month(q.start, false), b = month(q.end, true);
        if (a < from || b > to) throw new Error(`cv.yaml: "${q.short}" falls outside "${e.title}"`);
        const point = (e.points ?? []).findIndex((t: string) => t.includes(q.short));
        if (point < 0) throw new Error(`cv.yaml: no point of "${e.title}" mentions "${q.short}"`);
        return {
          ...q, id: `${prefix}-${i + 1}-${n + 1}`, dates: `${say(q.start)} to ${say(q.end)}`, point,
          from: (to - b) / (to - from), size: (b - a) / (to - from), a: at(b), b: at(a),
          mid: at(q.label ? month(q.label, false) : (a + b) / 2),
        };
      }),
      points: e.points ?? [], short: e.short ?? e.org, kind: e.kind ?? 'work',
      a: at(to), b: at(from), mid: at(e.label ? month(e.label, false) : (from + to) / 2),
      exact: String(e.start).includes('-'), dates: `${say(e.start)} to ${say(e.end)}`,
    };
  });
}

export const work = read(cv.work, 'work');
export const education = read(cv.education, 'education');
export const periods = [...work, ...education];
export default cv;
