class BlackSeaMap extends CityMap {
    constructor() {
        super({
            key: 'black-sea',
            name: 'Black Sea',
            picture: 'resources/map-black-sea.png',
            description: '23 cities. Hunters can sail, the vampire cannot. The Assassin joins the hunt.',
            startCities: { 'van-helsing': 'bucharest', 'zdenek': 'odessa', 'assassin': 'constantinople' },
            startDistance: 3,
            lureRange: { nearest: 4, farthest: 6 },
            seaNames: [
                { text: 'Black Sea', x: 430, y: 352, size: 22 },
                { text: 'Sea of Azov', x: 535, y: 170, size: 13 },
                { text: 'Aegean Sea', x: 46, y: 604, size: 12 }
            ],
            regions: {
                'steppe': { name: 'the Steppe', color: 0xc08a2e },
                'balkans': { name: 'the Balkans', color: 0x6f8f3a },
                'anatolia': { name: 'Anatolia', color: 0xb0323c },
                'north-caucasus': { name: 'the North Caucasus', color: 0x7a5aa8 },
                'south-caucasus': { name: 'the South Caucasus', color: 0x2f7f9a }
            },
            cities: [
                { key: 'chisinau', name: 'Chișinău', region: 'steppe', x: 179, y: 116, label: 'top' },
                { key: 'odessa', name: 'Odessa', region: 'steppe', x: 265, y: 149, label: 'right' },
                { key: 'zaporozhye', name: 'Zaporozhye', region: 'steppe', x: 471, y: 62, label: 'top' },
                { key: 'donetsk', name: 'Donetsk', region: 'steppe', x: 594, y: 50, label: 'right' },
                { key: 'sevastopol', name: 'Sevastopol', region: 'steppe', x: 395, y: 262, label: 'bottom' },
                { key: 'bucharest', name: 'Bucharest', region: 'balkans', x: 58, y: 277, label: 'bottom' },
                { key: 'constanta', name: 'Constanța', region: 'balkans', x: 168, y: 293, label: 'right' },
                { key: 'varna', name: 'Varna', region: 'balkans', x: 134, y: 351, label: 'left' },
                { key: 'burgas', name: 'Burgas', region: 'balkans', x: 113, y: 394, label: 'left' },
                { key: 'constantinople', name: 'Constantinople', region: 'balkans', x: 184, y: 486, label: 'left' },
                { key: 'izmit', name: 'Izmit', region: 'anatolia', x: 250, y: 505, label: 'right' },
                { key: 'bursa', name: 'Bursa', region: 'anatolia', x: 192, y: 552, label: 'left' },
                { key: 'izmir', name: 'Izmir', region: 'anatolia', x: 101, y: 635, label: 'bottom' },
                { key: 'ankara', name: 'Ankara', region: 'anatolia', x: 364, y: 544, label: 'top' },
                { key: 'konya', name: 'Konya', region: 'anatolia', x: 346, y: 660, label: 'bottom' },
                { key: 'krasnodar', name: 'Krasnodar', region: 'north-caucasus', x: 649, y: 240, label: 'top' },
                { key: 'sochi', name: 'Sochi', region: 'north-caucasus', x: 684, y: 328, label: 'left' },
                { key: 'stavropol', name: 'Stavropol', region: 'north-caucasus', x: 788, y: 240, label: 'top' },
                { key: 'vladikavkaz', name: 'Vladikavkaz', region: 'north-caucasus', x: 905, y: 363, label: 'top' },
                { key: 'kutaisi', name: 'Kutaisi', region: 'south-caucasus', x: 823, y: 403, label: 'right' },
                { key: 'batumi', name: 'Batumi', region: 'south-caucasus', x: 773, y: 446, label: 'bottom' },
                { key: 'tbilisi', name: 'Tbilisi', region: 'south-caucasus', x: 920, y: 446, label: 'left' },
                { key: 'yerevan', name: 'Yerevan', region: 'south-caucasus', x: 899, y: 521, label: 'bottom' }
            ],
            roads: [
                'bucharest: chisinau odessa constanta varna burgas',
                'chisinau: odessa constanta zaporozhye',
                'odessa: zaporozhye',
                'zaporozhye: donetsk sevastopol',
                'sevastopol: krasnodar',
                'donetsk: krasnodar stavropol',
                'krasnodar: stavropol sochi',
                'sochi: stavropol kutaisi',
                'stavropol: vladikavkaz',
                'vladikavkaz: kutaisi tbilisi',
                'kutaisi: batumi tbilisi',
                'tbilisi: yerevan',
                'batumi: yerevan ankara',
                'yerevan: ankara',
                'ankara: izmit bursa konya',
                'konya: bursa izmir',
                'izmir: bursa',
                'bursa: izmit',
                'izmit: constantinople',
                'constantinople: burgas',
                'burgas: varna',
                'varna: constanta'
            ],
            roadBends: { 'sevastopol-krasnodar': -50, 'batumi-ankara': -30, 'yerevan-ankara': -70, 'sochi-kutaisi': -24 },
            seaRoutes: [
                'odessa: constantinople sevastopol constanta',
                'varna: sevastopol constantinople',
                'burgas: sevastopol',
                'constantinople: sevastopol batumi',
                'sevastopol: sochi batumi',
                'sochi: batumi'
            ],
            seaBends: {
                'odessa-constantinople': -30, 'odessa-sevastopol': 60, 'odessa-constanta': -70, 'varna-sevastopol': 20,
                'varna-constantinople': -90, 'burgas-sevastopol': 40, 'constantinople-sevastopol': 30, 'constantinople-batumi': -150,
                'sevastopol-sochi': 50, 'sevastopol-batumi': 30, 'sochi-batumi': 40
            }
        });
    }
}
