import Foundation

/// Lightweight app-level localisation (English + Finnish), selected from the
/// device language. Kept in-code so the whole UI is bilingual without external
/// resource wiring; `{n}`-style tokens are interpolated by `t(_:_: )`.
enum L10n {
    static let strings: [String: [String: String]] = [
        "en": [
            "appName": "Nearest Pharmacy",
            "tagline": "Find the nearest open pharmacy to you.",
            "useMyLocation": "Use my location",
            "locating": "Finding you…",
            "searchPlaceholder": "Search a city, address or postcode",
            "openNowOnly": "Open now only",
            "resultsNear": "Pharmacies near %@",
            "open": "Open", "closed": "Closed", "hoursUnknown": "Hours unknown",
            "walk": "%d min walk",
            "directions": "Directions", "call": "Call", "website": "Website",
            "wheelchair": "Step-free access", "nearest": "Nearest",
            "retry": "Try again", "widen": "Search a wider area",
            "errorData": "Could not load pharmacy data. Check your connection and try again.",
            "errorGeoDenied": "Location access was denied. Search by place name instead.",
            "errorGeoUnavailable": "Your location is unavailable right now. Try searching instead.",
            "noResults": "No pharmacies found nearby. Try widening the search.",
            "attribution": "Pharmacy data © OpenStreetMap contributors",
            "resultsCount": "%d found",
        ],
        "fi": [
            "appName": "Lähin apteekki",
            "tagline": "Löydä lähin avoinna oleva apteekki.",
            "useMyLocation": "Käytä sijaintiani",
            "locating": "Etsitään sijaintiasi…",
            "searchPlaceholder": "Hae kaupunki, osoite tai postinumero",
            "openNowOnly": "Vain nyt auki",
            "resultsNear": "Apteekit lähellä: %@",
            "open": "Auki", "closed": "Suljettu", "hoursUnknown": "Aukioloajat tuntemattomat",
            "walk": "%d min kävely",
            "directions": "Reittiohjeet", "call": "Soita", "website": "Sivusto",
            "wheelchair": "Esteetön kulku", "nearest": "Lähin",
            "retry": "Yritä uudelleen", "widen": "Hae laajemmalta alueelta",
            "errorData": "Apteekkitietoja ei voitu ladata. Tarkista yhteys ja yritä uudelleen.",
            "errorGeoDenied": "Sijainnin käyttö estettiin. Hae paikan nimellä.",
            "errorGeoUnavailable": "Sijaintisi ei ole juuri nyt saatavilla. Kokeile hakua.",
            "noResults": "Lähistöltä ei löytynyt apteekkeja. Laajenna hakua.",
            "attribution": "Apteekkitiedot © OpenStreetMap-tekijät",
            "resultsCount": "%d löytyi",
        ],
    ]

    static var lang: String {
        let code = Locale.current.language.languageCode?.identifier ?? "en"
        return strings[code] != nil ? code : "en"
    }

    static func t(_ key: String) -> String {
        strings[lang]?[key] ?? strings["en"]?[key] ?? key
    }

    static func t(_ key: String, _ arg: CVarArg) -> String {
        String(format: t(key), arg)
    }
}
