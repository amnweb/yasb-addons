.pragma library
.import "en.js" as English
.import "pt-BR.js" as BrazilianPortuguese

var languages = [
    { code: "en", label: "English", locale: "en_US", messages: English.messages },
    { code: "pt-BR", label: "Português (Brasil)", locale: "pt_BR", messages: BrazilianPortuguese.messages }
]

function languageFor(code) {
    return languages.find(language => language.code === code) ?? languages[0]
}

function translate(key, language) {
    if (Object.prototype.hasOwnProperty.call(language.messages, key))
        return language.messages[key]
    return Object.prototype.hasOwnProperty.call(English.messages, key) ? English.messages[key] : key
}
