// Loads cv.yaml and lays the periods out along the timeline.
import fs from 'node:fs';
import { load } from 'js-yaml';

export interface Period {
  title: string; org: string; short: string; points: string[];
  id: string; dates: string;
  first: number; last: number;   // calendar years; last is this year for "present"
  present: boolean;
  a: number; b: number;          // where the bar starts and ends, 0 (newest) to 1 (oldest)
}

const cv = load(fs.readFileSync('src/data/cv.yaml', 'utf8')) as any;
const thisYear = new Date().getFullYear();

function read(list: any[] | undefined, prefix: string): Period[] {
  return (list ?? []).map((e, i) => {
    const present = String(e.end).toLowerCase() === 'present';
    const first = Number(e.start), last = present ? thisYear : Number(e.end);
    for (const y of [first, last]) {
      if (!Number.isInteger(y) || y < 1950 || y > thisYear + 1) throw new Error(`cv.yaml: "${e.title}" needs start and end as years, end can be present`);
    }
    if (last < first) throw new Error(`cv.yaml: "${e.title}" ends before it starts`);
    return {
      ...e, id: `${prefix}-${i + 1}`, points: e.points ?? [], short: e.short ?? e.org, first, last, present, a: 0, b: 0,
      dates: present ? `${first} to now` : first === last ? `${first}` : `${first} to ${last}`,
    };
  });
}

export const work = read(cv.work, 'work');
export const education = read(cv.education, 'education');
export const periods = [...work, ...education];

// The timeline is a sequence, not a calendar: periods follow each other in
// page order, and longer ones get a longer bar without crowding out the rest.
const size = (p: Period) => Math.sqrt(p.last - p.first + 1);
const total = periods.reduce((sum, p) => sum + size(p), 0);
let pos = 0;
for (const p of periods) { p.a = pos / total; pos += size(p); p.b = pos / total; }

export default cv;
