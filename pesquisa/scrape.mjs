import gplay from 'google-play-scraper';
import fs from 'fs';

const apps = {
  youversion: 'com.sirma.mobile.bible.android',
  offline_kjv: 'com.offline.bible',
  biblia_versiculos: 'kjv.bible.kingjamesbible',
  mrrocco: 'com.bestweatherfor.bibleoffline_pt_ra',
  glorify: 'com.glorify.app',
  harpa_aleluiah: 'br.com.aleluiah_apps.hinario.harpa_crista',
  harpa_feminina: 'br.com.aleluiah_apps.hinario.harpa_crista.feminino',
  ccb5: 'br.com.aleluiah_apps.hinario.ccb5',
  harpa_rall: 'com.rallapps.harpacrista',
  hallow: 'app.hallow.android',
  oremus: 'com.oremus.catholic.bible.rosary.prayer',
  liturgia: 'com.greencode.catholic',
};

const out = process.argv[2] || 'data';
fs.mkdirSync(out, { recursive: true });
const MAX = 3000;

async function pull(appId, sort) {
  let all = [], token;
  while (all.length < MAX) {
    const r = await gplay.reviews({ appId, lang: 'pt', country: 'br', sort, num: 150, paginate: true, nextPaginationToken: token });
    all.push(...r.data);
    token = r.nextPaginationToken;
    if (!token || !r.data.length) break;
  }
  return all;
}

for (const [k, id] of Object.entries(apps)) {
  if (fs.existsSync(`${out}/${k}.json`)) continue;
  try {
    const d = await gplay.app({ appId: id, lang: 'pt', country: 'br' });
    const recent = await pull(id, gplay.sort.NEWEST);
    const helpful = await pull(id, gplay.sort.HELPFULNESS);
    const map = new Map();
    for (const r of [...helpful, ...recent]) map.set(r.id, { score: r.score, text: r.text, thumbs: r.thumbsUp, date: r.date, version: r.version, reply: r.replyText ? 1 : 0 });
    const reviews = [...map.values()].filter(r => r.text && r.text.length > 15);
    fs.writeFileSync(`${out}/${k}.json`, JSON.stringify({
      key: k, id, title: d.title, installs: d.maxInstalls, score: d.score, ratings: d.ratings, histogram: d.histogram,
      free: d.free, offersIAP: d.offersIAP, iapRange: d.IAPRange, adSupported: d.adSupported, containsAds: d.containsAds,
      genre: d.genre, updated: d.updated, version: d.version, developer: d.developer, summary: d.summary,
      description: d.description, recentChanges: d.recentChanges, reviews,
    }, null, 1));
    console.log(k, 'reviews:', reviews.length, 'iap:', d.IAPRange);
  } catch (e) { console.log(k, 'ERR', e.message); }
}

