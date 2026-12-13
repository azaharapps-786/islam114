# Content sources and release verification

| Content | Source or identification | Status |
| --- | --- | --- |
| Prayer timetable | [AlAdhan API](https://aladhan.com/prayer-times-api) | Runtime endpoint confirmed in code. |
| Lato Regular and Bold | Łukasz Dziedzic / tyPoland, [Google Fonts license](https://github.com/google/fonts/blob/main/ofl/lato/OFL.txt) | SIL Open Font License notice included. |
| Quran Arabic, translations, tafseer, transliteration | Bundled editions in `assets/data/quran_*.json` | Confirm the exact upstream revision, translator or publisher, redistribution terms and required notices for each file. |
| Quran dictionary | Word index in `assets/dictionaries/quran_dictionary_english.json`; aligned verse translations come from bundled editions | Confirm upstream word-index provenance and permissions. Verse translations and English glosses are distinct. |
| Sahih al-Bukhari | Imam Muhammad ibn Ismail al-Bukhari; bundled Arabic and English JSON | Confirm the English edition, digital dataset revision and rights; matching a public dataset's shape alone is insufficient. |
| Islamic library | The Harmony of Two Books, with in-book bibliography | Verify author and editor approvals and identify rights for any excerpts. |
| Quran typeface, audio, artwork | Bundled Uthmanic Hafs typeface, azan and sound effects, icons, images and animations | Confirm exact source and redistribution license for each third-party asset. |

This inventory records what can be substantiated from the project. Complete the outstanding verification before public distribution. A source credit does not grant permission. A store privacy policy and any store data disclosures should reflect the production build and service configuration.

## Before distributing the release

- Keep written permission or a copy of the governing license for each third-party edition, recording, font and artwork. Record the author or publisher, exact version, source URL, which builds and stores are covered, and any required notices. Remove or replace material if its distribution rights cannot be established.
- Verify the privacy policy against the signed production build. The code uses AlAdhan for prayer times, platform geocoding for naming a location, and Firebase Cloud Firestore for configuration and notices. Document actual collection, sharing, retention, deletion and developer contact for each service. Publish the completed policy on an accessible web page and use matching information in Google Play's Data safety form.
- Respond to source and rights reports at azaharapps@gmail.com. Keep a record of any correction or removal.

Official references: [Google Play intellectual property policy](https://support.google.com/googleplay/android-developer/answer/9888072), [Google Play User Data policy](https://support.google.com/googleplay/android-developer/answer/10144311), [Cloud Firestore documentation](https://firebase.google.com/docs/firestore).
