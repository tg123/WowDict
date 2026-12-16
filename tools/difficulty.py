"""Source-language commonness levels for all general dictionary builders."""

from functools import lru_cache

# Lower Zipf bounds for levels 1..9; unlisted and rarer words are level 10.
ZIPF_BOUNDS = (5.5, 5.0, 4.7, 4.4, 4.1, 3.8, 3.5, 3.2, 3.0)
LANGUAGES = {
    "enUS": "en", "deDE": "de", "frFR": "fr", "esES": "es", "esMX": "es",
    "itIT": "it", "ptBR": "pt", "ruRU": "ru", "koKR": "ko",
    "zhCN": "zh", "zhTW": "zh",
}


@lru_cache(maxsize=100000)
def word_level(word, locale):
    """Rate the source word, never its translation or English pivot.

    wordfreq normalizes both Chinese scripts and estimates multi-token phrases
    with language-aware tokenization. Missing corpus words are rare, not easy.
    """
    # build_wow imports build_dict's parsing helpers without needing wordfreq.
    from wordfreq import zipf_frequency

    frequency = zipf_frequency(word, LANGUAGES[locale.split(",")[0]])
    for level, bound in enumerate(ZIPF_BOUNDS, 1):
        if frequency >= bound:
            return level
    return 10
