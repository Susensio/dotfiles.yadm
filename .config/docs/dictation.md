# Dictation facts

Measured facts about Superwhisper on this machine; the Omarchy wiring (bindings, bootstrap) is in [omarchy.md](omarchy.md#dictation-superwhisper).

## Cloud versus offline fallback

Measured 2026-12-01 on this laptop (Intel Iris Xe, Vulkan), language `auto`, one 45 s clip through `superwhisper transcribe`, three runs per mode; recheck after a Superwhisper update.
A 35 s clip earlier that day gave the same ordering (cloud 2.1-2.6 s, Offline 8.9-9.3 s).
Cloud mode falls back to the installed offline models by itself when there is no connection (1.2.0); the switch was not tested, and a slow or failing cloud while online is not documented to trigger it.
Offline needs the cohere, cleanup, vocabulary and voice-detection models (2.3 GB); Offline Lite needs the 0.5 GB Parakeet TDT 0.6B v3 model and covers 25 European languages.

| | Audio to text | Recognition | Cleanup |
| --- | --- | --- | --- |
| Cloud | 2.3-3.6 s | 1.8-2.8 s | 0.1-0.2 s |
| Offline (Cohere q4 + S1 Mini) | 7.8-10.1 s | 4.3-6.1 s | 3.0-3.6 s |
| Offline Lite (Parakeet v3) | 8.5-11.3 s | 7.9-10.8 s | none |

Lite is no faster than Offline here and varies more run to run; it also writes no cleanup, so it lowercases sentence starts and drops "3:45" and "$1,200" to "345" and "twelve hundred dollars".
Offline kept "3:45", "$1,200" and commas, and lowercased sentence starts.
Both offline modes and cloud misheard "yadm" and "Hyprland"; vocabulary entries would fix that.
Offline and Lite also cut the end ("handles numbers, names and puns."), the first Offline run garbled it further.

Cloud with `auto` rendered the last sentence ("the quick brown fox jumps over the lazy dog ...") in Spanish, a different mistranslation each run, though both offline modes heard it as English.
Auto language is why cloud was chosen ([omarchy.md](omarchy.md#dictation-superwhisper)); forcing `en` would avoid this but give up the Spanish detection.

## Spanish and English with `auto`

Measured 2026-12-01, same setup, one clip per language (40 s Spanish, 35 s English, one language per clip), two runs per mode.
Every mode wrote Spanish as Spanish and English as English, so `auto` works per clip for both offline modes too.
Offline's S1 Mini cleanup does nothing on Spanish (cleanup 0 ms), so Spanish output is raw recognition; Lite labels Spanish clips `en` in its status but transcribes them correctly.

| | Spanish clip | English clip |
| --- | --- | --- |
| Cloud | 2.1-2.7 s | 1.9-2.1 s |
| Offline | 4.6 s | 6.0 s (one run 18.9 s, slow cleanup load) |
| Offline Lite | 5.7-6.6 s | 4.6-5.0 s |

Quality: cloud was best on both (capitalised, "3:45 PM", "$1,200", correct commas); it misheard "yadm" and "Hyprland" and, in English, "pull request" ("PAL request").
Offline kept punctuation and numbers but lowercased English sentence starts and misspelt "Okonkwo"; its Spanish was as good as Lite's with capital letters.
Lite lowercased everything, spelled English numbers out ("three forty five PM") and wrote "tride" for "try".
Offline here was faster than the 45 s English clip of the earlier section (7.8-10.1 s), so offline timings vary with clip length and model warm-up.
