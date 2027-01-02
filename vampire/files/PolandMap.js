class PolandMap extends CityMap {
    constructor() {
        super({
            key: 'poland',
            name: 'Poland',
            picture: 'resources/map-poland.png',
            description: '16 cities. A smaller map, easier for the hunters. Zagłoba joins the hunt.',
            startCities: { 'van-helsing': 'krakow', 'zdenek': 'lublin', 'zagloba': 'warsaw' },
            startDistance: 2,
            lureRange: { nearest: 3, farthest: 4 },
            garlicNeighbours: 0,
            victimsWithoutGarlic: 1,
            seaNames: [
                { text: 'Baltic Sea', x: 250, y: 62, size: 19 }
            ],
            regions: {
                'north': { name: 'the North', color: 0x2f7f9a },
                'east': { name: 'the East', color: 0x7a5aa8 },
                'south': { name: 'the South', color: 0xb0323c },
                'west': { name: 'the West', color: 0xc08a2e }
            },
            cities: [
                { key: 'szczecin', name: 'Szczecin', region: 'north', x: 126, y: 196, label: 'left' },
                { key: 'gdansk', name: 'Gdańsk', region: 'north', x: 454, y: 99, label: 'right' },
                { key: 'olsztyn', name: 'Olsztyn', region: 'north', x: 600, y: 158, label: 'top' },
                { key: 'bydgoszcz', name: 'Bydgoszcz', region: 'north', x: 402, y: 230, label: 'left' },
                { key: 'bialystok', name: 'Białystok', region: 'east', x: 815, y: 229, label: 'right' },
                { key: 'warsaw', name: 'Warsaw', region: 'east', x: 643, y: 328, label: 'right' },
                { key: 'lublin', name: 'Lublin', region: 'east', x: 768, y: 436, label: 'right' },
                { key: 'kielce', name: 'Kielce', region: 'east', x: 612, y: 478, label: 'right' },
                { key: 'opole', name: 'Opole', region: 'south', x: 396, y: 500, label: 'left' },
                { key: 'katowice', name: 'Katowice', region: 'south', x: 484, y: 545, label: 'bottom' },
                { key: 'krakow', name: 'Kraków', region: 'south', x: 557, y: 567, label: 'bottom' },
                { key: 'rzeszow', name: 'Rzeszów', region: 'south', x: 722, y: 569, label: 'right' },
                { key: 'gorzow', name: 'Gorzów', region: 'west', x: 181, y: 273, label: 'left' },
                { key: 'poznan', name: 'Poznań', region: 'west', x: 316, y: 308, label: 'left' },
                { key: 'lodz', name: 'Łódź', region: 'west', x: 519, y: 380, label: 'left' },
                { key: 'wroclaw', name: 'Wrocław', region: 'west', x: 324, y: 451, label: 'left' }
            ],
            roads: [
                'szczecin: gorzow bydgoszcz gdansk',
                'gdansk: bydgoszcz olsztyn',
                'olsztyn: bydgoszcz bialystok warsaw',
                'bialystok: warsaw lublin',
                'bydgoszcz: poznan lodz',
                'gorzow: poznan wroclaw',
                'poznan: wroclaw lodz',
                'warsaw: lodz kielce lublin',
                'lodz: kielce opole',
                'wroclaw: opole',
                'opole: katowice',
                'katowice: krakow kielce',
                'krakow: kielce rzeszow',
                'kielce: rzeszow',
                'rzeszow: lublin'
            ],
            railways: [
                'warsaw: szczecin wroclaw',
                'gdansk: krakow',
                'poznan: lublin'
            ],
            railwayBends: {
                'warsaw-szczecin': -40, 'warsaw-wroclaw': 80, 'gdansk-krakow': -70, 'poznan-lublin': 110
            }
        });
    }
}
