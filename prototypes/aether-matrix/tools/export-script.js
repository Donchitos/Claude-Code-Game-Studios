// Exports the game's script to script.md so it can be read like a screenplay.
// Usage: node tools/export-script.js   (needs playwright; run from prototypes/aether-matrix)
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path');
(async () => {
  const b = await chromium.launch(); const p = await b.newPage();
  await p.goto('file://' + path.resolve(__dirname, '../index.html') + '?manual=1');
  const md = await p.evaluate(() => {
    reset(); state.recur = 2; // sample value for lines that quote it
    const T = x => typeof x === 'function' ? x(state) : x, o = [];
    const name = w => SPK[w] ? SPK[w].name : w;
    o.push('# Aether Matrix: script', '', 'Generated from `index.html` by `tools/export-script.js`. Edit the lines in `index.html`, then run the tool again.', '',
      'Reading guide: `[mood]` is the face shown. `-> label` is where a choice or jump goes. Lines with numbers (recurrence counts) show a sample value.', '');
    SCRIPT.forEach(n => {
      switch (n.t) {
        case 'label': o.push('', '### ' + n.id, ''); break;
        case 'goto': o.push('-> ' + n.id, ''); break;
        case 'if': o.push('_if condition: -> ' + n.go + '_', ''); break;
        case 'say': o.push('**' + name(n.who) + '** [' + n.m + ']: ' + T(n.s), ''); break;
        case 'nar': o.push('*' + T(n.s) + '*', ''); break;
        case 'choice': o.push('> **CHOICE:** ' + n.q); n.opts.forEach((x, i) => o.push('> ' + (i + 1) + '. ' + T(x.s) + '  -> ' + x.go + (x.ok ? '  (good answer)' : ''))); o.push(''); break;
        case 'day': o.push('', '---', '## ' + n.name + ' (' + n.sub + ')', ''); break;
        case 'card': if (n.v) o.push('_[card: ' + n.v + (n.hi != null ? ' step ' + n.hi : '') + ']_', ''); break;
        case 'board': o.push('_[CHECK BOARD: case ' + n.c.slice(1) + ', ' + CASES[n.c].title + ']_', ''); break;
        case 'trace': o.push('_[TRACE: case ' + n.c.slice(1) + ']_', ''); break;
        case 'casc': o.push('_[RESULT ANIMATION for the chosen fix]_', ''); break;
        case 'recur': o.push('_[if case ' + n.c.slice(1) + ' was not fixed at the source, its error comes back: see "Comebacks"]_', ''); break;
        case 'dash': o.push('_[ISSUE LOG screen]_', ''); break;
        case 'end': o.push('_[END: see "Endings"]_', ''); break;
      }
    });
    o.push('', '---', '## Case data', '');
    Object.keys(CASES).forEach(k => {
      const c = CASES[k]; o.push('### Case ' + k.slice(1) + ': ' + c.title, '', 'Dataset: `' + c.dataset + '`', '', '| ' + c.cols.map(x => x[0]).join(' | ') + ' |', '|' + c.cols.map(() => '---').join('|') + '|');
      c.rows.forEach(r => o.push('| ' + r.map(v => v === '' ? 'NULL' : v).join(' | ') + ' |'));
      o.push('', '**Checks that find something:**');
      c.checks.forEach(x => o.push('- ' + x.rule + ' on ' + (x.cols ? x.cols.map(i => c.cols[i][0]).join(' / ') : 'the dataset') + ': ' + x.cond + (x.req ? '' : ' (optional, shows a symptom)') + '. ' + x.extra));
      o.push('', '**Hint:** ' + c.hint, '', '**Trace, step by step:**');
      c.nodes.forEach((x, i) => o.push((i + 1) + '. ' + PIPE[i].n + (i === c.root ? ' (ORIGIN)' : '') + ': ' + x[1]));
      o.push('', c.why, '');
    });
    o.push('## Comebacks (when an error was only corrected or worked around)', '');
    Object.keys(RECUR).forEach(k => ['patch', 'guess'].forEach(kind => { o.push('**Case ' + k.slice(1) + ', ' + (kind === 'patch' ? 'corrected report' : 'workaround') + ':**'); RECUR[k][kind].forEach(l => o.push('- ' + name(l[0]) + ' [' + l[1] + ']: ' + l[2])); o.push(''); }));
    o.push('## Gerald, step by step (by number of source fixes so far)', ''); Object.keys(GERALD).forEach(k => { o.push('**After fix ' + k + ':**'); GERALD[k].forEach(l => o.push('- ' + (l.who ? name(l.who) + ' [' + l.m + ']: ' : 'Narration: ') + l.s)); o.push(''); });
    o.push('## Endings', ''); Object.keys(ENDINGS).forEach(k => o.push('**' + ENDINGS[k].name + '**: ' + ENDINGS[k].text, ''));
    return o.join('\n');
  });
  fs.writeFileSync(path.resolve(__dirname, '../script.md'), md); console.log('script.md', md.split('\n').length, 'lines'); await b.close();
})();
