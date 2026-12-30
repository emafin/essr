// Test the scheduling and iCalendar functions of the current browser release.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const crypto = require('node:crypto');
const source = fs.readFileSync(__dirname + '/../docs/index.html', 'utf8');
const script = source.split('<script>')[1].split('</script>')[0];
const core = script.split('addSurvey();screenshotLinks();')[0];
const context = { console, Intl, Date, Math, TextEncoder, URL, crypto };
vm.createContext(context);
vm.runInContext(core + String.raw`
const survey = {
  title: 'Test, café; study', message: 'Please respond.',
  url: 'www.google.com', duration: 30, alerts: '0,10,20',
  mode: 'random', seed: '42', start: '2027-01-04', days: 14,
  dayMode: 'specific', weekdays: [1,2], tz: 'floating',
  windows: [['09:00','11:00'], ['13:00','15:00']]
};
const second = {
  ...survey, title: 'Second survey', url: 'https://example.org/',
  mode: 'fixed', seed: '', start: '2027-03-27', days: 3,
  dayMode: 'all', tz: 'Europe/London', alerts: '0,-5,10',
  windows: [['20:30']]
};
const config = {project:'Test project', surveys:[survey,second]};
const generated = generateProject(config);
const range = dateRange(survey);
const shifted = dateRange({...survey,start:'2027-01-06',days:2});
const noAlerts = generateProject({project:'No alerts',surveys:[{...survey,alerts:''}]});
const sixAlerts = generateProject({project:'Six alerts',surveys:[{...survey,days:1,alerts:'0,5,10,15,20,25,25'}]});
const plain = generateProject({project:'Plain URL',surveys:[{...survey,days:1,url:'not a URL'}]});
globalThis.out = {
  result:generated, range, shifted, ics:ics(config,generated.e),
  repro:JSON.stringify(generated)===JSON.stringify(generateProject(config)),
  noAlerts:ics(noAlerts.c,noAlerts.e), sixAlerts:ics(sixAlerts.c,sixAlerts.e),
  plain:ics(plain.c,plain.e),
  dst:[utcFor('2027-03-27',540,'Europe/London').toISOString(),
       utcFor('2027-03-28',540,'Europe/London').toISOString(),
       utcFor('2027-03-28',540,'Europe/Luxembourg').toISOString()]
};
`, context);
const o = context.out;
assert.equal(o.range.days,14);
assert.equal(o.range.first,'2027-01-04');
assert.equal(o.range.end,'2027-02-16');
assert.equal(o.shifted.first,'2027-01-11');
assert.equal(o.shifted.end,'2027-01-12');
assert.equal(o.result.e.length,31);
assert(o.repro);
assert.equal(o.dst[0],'2027-03-27T09:00:00.000Z');
assert.equal(o.dst[1],'2027-03-28T08:00:00.000Z');
assert.equal(o.dst[2],'2027-03-28T07:00:00.000Z');
assert.equal(o.ics.match(/BEGIN:VEVENT/g).length,31);
assert.equal(o.ics.match(/BEGIN:VALARM/g).length,93);
assert(o.ics.includes('TRIGGER:-PT5M'));
assert(o.ics.includes('TRIGGER:PT10M'));
assert(o.ics.includes('URL:https://www.google.com/'));
assert(o.ics.includes('URL:https://example.org/'));
assert(o.ics.includes('Test\\, café\\; study'));
assert(o.ics.split('\r\n').every(l=>Buffer.byteLength(l)<=75));
const dates = o.ics.split('\r\n').filter(l=>l.startsWith('DTSTART:'));
assert.equal(dates.filter(l=>l.endsWith('Z')).length,3);
assert.equal(dates.filter(l=>!l.endsWith('Z')).length,28);
assert(o.result.e.filter(e=>e.survey.title==='Second survey').every(e=>e.time==='20:30'));
assert.equal(o.noAlerts.match(/BEGIN:VALARM/g),null);
assert.equal(o.sixAlerts.match(/BEGIN:VALARM/g).length,12);
assert(!o.plain.includes('\r\nURL:'));
console.log('Passed: selected weekdays, inclusive end dates, multiple surveys, fixed and reproducible semi-random times, optional and multiple reminders, URLs, per-survey time zones, DST, iCalendar escaping and line folding.');
