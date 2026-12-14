class CityMap {
    constructor() {
        this.regions = {
            'transylvania': { name: 'Transylvania', color: 0xb0323c },
            'black-sea': { name: 'the Black Sea', color: 0x2f7f9a },
            'balkans': { name: 'the Balkans', color: 0x6f8f3a },
            'danube': { name: 'the Danube', color: 0xc08a2e },
            'north': { name: 'the North', color: 0x7a5aa8 }
        };
        this.cities = [
            { key: 'bistrita', name: 'Bistrița', region: 'transylvania', x: 577, y: 268, label: 'top' },
            { key: 'cluj', name: 'Cluj', region: 'transylvania', x: 528, y: 308, label: 'left' },
            { key: 'targu-mures', name: 'Târgu Mureș', region: 'transylvania', x: 586, y: 316, label: 'right' },
            { key: 'sighisoara', name: 'Sighișoara', region: 'transylvania', x: 612, y: 352, label: 'right' },
            { key: 'brasov', name: 'Brașov', region: 'transylvania', x: 638, y: 394, label: 'right' },
            { key: 'sibiu', name: 'Sibiu', region: 'transylvania', x: 560, y: 388, label: 'bottom' },
            { key: 'alba-iulia', name: 'Alba Iulia', region: 'transylvania', x: 524, y: 360, label: 'left' },
            { key: 'timisoara', name: 'Timișoara', region: 'transylvania', x: 410, y: 385, label: 'bottom' },
            { key: 'ploiesti', name: 'Ploiești', region: 'black-sea', x: 654, y: 440, label: 'left' },
            { key: 'bucharest', name: 'Bucharest', region: 'black-sea', x: 662, y: 488, label: 'bottom' },
            { key: 'craiova', name: 'Craiova', region: 'black-sea', x: 541, y: 491, label: 'left' },
            { key: 'galati', name: 'Galați', region: 'black-sea', x: 758, y: 409, label: 'right' },
            { key: 'iasi', name: 'Iași', region: 'black-sea', x: 735, y: 282, label: 'right' },
            { key: 'constanta', name: 'Constanța', region: 'black-sea', x: 784, y: 501, label: 'right' },
            { key: 'varna', name: 'Varna', region: 'black-sea', x: 748, y: 572, label: 'right' },
            { key: 'odessa', name: 'Odessa', region: 'black-sea', x: 892, y: 332, label: 'top' },
            { key: 'belgrade', name: 'Belgrade', region: 'balkans', x: 376, y: 460, label: 'bottom' },
            { key: 'novi-sad', name: 'Novi Sad', region: 'balkans', x: 332, y: 422, label: 'left' },
            { key: 'nis', name: 'Niš', region: 'balkans', x: 444, y: 564, label: 'right' },
            { key: 'sofia', name: 'Sofia', region: 'balkans', x: 517, y: 610, label: 'right' },
            { key: 'plovdiv', name: 'Plovdiv', region: 'balkans', x: 590, y: 651, label: 'right' },
            { key: 'skopje', name: 'Skopje', region: 'balkans', x: 420, y: 661, label: 'bottom' },
            { key: 'sarajevo', name: 'Sarajevo', region: 'balkans', x: 266, y: 525, label: 'left' },
            { key: 'zagreb', name: 'Zagreb', region: 'balkans', x: 142, y: 381, label: 'left' },
            { key: 'budapest', name: 'Budapest', region: 'danube', x: 298, y: 257, label: 'right' },
            { key: 'debrecen', name: 'Debrecen', region: 'danube', x: 430, y: 255, label: 'bottom' },
            { key: 'szeged', name: 'Szeged', region: 'danube', x: 355, y: 349, label: 'right' },
            { key: 'pecs', name: 'Pécs', region: 'danube', x: 257, y: 362, label: 'bottom' },
            { key: 'bratislava', name: 'Bratislava', region: 'danube', x: 212, y: 212, label: 'right' },
            { key: 'vienna', name: 'Vienna', region: 'danube', x: 158, y: 202, label: 'left' },
            { key: 'graz', name: 'Graz', region: 'danube', x: 114, y: 289, label: 'left' },
            { key: 'brno', name: 'Brno', region: 'danube', x: 174, y: 132, label: 'right' },
            { key: 'praha', name: 'Praha', region: 'north', x: 63, y: 68, label: 'top' },
            { key: 'krakow', name: 'Kraków', region: 'north', x: 344, y: 69, label: 'top' },
            { key: 'przemysl', name: 'Przemyśl', region: 'north', x: 486, y: 92, label: 'top' },
            { key: 'lwow', name: 'Lwów', region: 'north', x: 556, y: 84, label: 'top' },
            { key: 'tarnopol', name: 'Tarnopol', region: 'north', x: 633, y: 107, label: 'top' },
            { key: 'chernivtsi', name: 'Chernivtsi', region: 'north', x: 651, y: 199, label: 'right' },
            { key: 'uzhhorod', name: 'Uzhhorod', region: 'north', x: 466, y: 178, label: 'right' },
            { key: 'kosice', name: 'Košice', region: 'north', x: 408, y: 166, label: 'left' }
        ];
        this.roads = this.parseLinks([
            'bistrita: cluj targu-mures chernivtsi iasi',
            'cluj: targu-mures alba-iulia debrecen',
            'targu-mures: sighisoara',
            'sighisoara: sibiu brasov',
            'sibiu: alba-iulia brasov craiova',
            'alba-iulia: timisoara',
            'timisoara: szeged belgrade craiova',
            'brasov: ploiesti',
            'ploiesti: bucharest galati',
            'bucharest: craiova constanta varna',
            'galati: iasi constanta odessa',
            'iasi: chernivtsi odessa',
            'constanta: varna',
            'craiova: sofia',
            'varna: plovdiv',
            'belgrade: novi-sad nis sarajevo',
            'nis: sofia skopje',
            'sofia: plovdiv skopje',
            'plovdiv: skopje',
            'skopje: sarajevo',
            'sarajevo: zagreb',
            'novi-sad: szeged pecs',
            'zagreb: pecs graz',
            'budapest: szeged debrecen pecs bratislava kosice',
            'debrecen: uzhhorod szeged',
            'vienna: bratislava graz brno praha',
            'bratislava: brno',
            'graz: pecs',
            'brno: praha krakow',
            'praha: krakow',
            'krakow: kosice przemysl',
            'przemysl: lwow kosice',
            'lwow: tarnopol uzhhorod',
            'uzhhorod: kosice',
            'tarnopol: chernivtsi odessa'
        ]);
        this.railways = this.parseLinks([
            'vienna: budapest krakow zagreb',
            'budapest: belgrade cluj',
            'belgrade: sofia',
            'sofia: varna',
            'cluj: brasov',
            'brasov: bucharest',
            'bucharest: iasi',
            'iasi: lwow',
            'lwow: krakow'
        ]);
        this.railwayBends = {
            'vienna-budapest': 60, 'vienna-krakow': -20, 'vienna-zagreb': -20, 'budapest-belgrade': 20,
            'budapest-cluj': 20, 'belgrade-sofia': -30, 'sofia-varna': 20, 'cluj-brasov': 30,
            'brasov-bucharest': 60, 'bucharest-iasi': 40, 'iasi-lwow': -90, 'lwow-krakow': 50
        };
        this.roadDistancesFrom = {};
        this.dayMoveDistancesFrom = {};
        this.citiesByKey = Object.fromEntries(this.cities.map(city => [city.key, city]));
        this.roadNeighbours = this.collectNeighbours(this.roads);
        this.railNeighbours = this.collectNeighbours(this.railways);
    }

    parseLinks(lines) {
        return lines.flatMap(line => {
            const [from, destinations] = line.split(': ');
            return destinations.split(' ').map(to => [from, to]);
        });
    }

    collectNeighbours(links) {
        const neighbours = Object.fromEntries(this.cities.map(city => [city.key, []]));
        for (const [from, to] of links) {
            neighbours[from].push(to);
            neighbours[to].push(from);
        }
        return neighbours;
    }

    find(key) {
        return this.citiesByKey[key];
    }

    regionName(cityKey) {
        return this.regions[this.find(cityKey).region].name;
    }

    roadDistances(from) {
        this.roadDistancesFrom[from] = this.roadDistancesFrom[from] || this.countSteps(from, key => this.roadNeighbours[key]);
        return this.roadDistancesFrom[from];
    }

    dayMoveDistances(from) {
        this.dayMoveDistancesFrom[from] = this.dayMoveDistancesFrom[from] || this.countSteps(from, key => this.hunterMoves(key, false));
        return this.dayMoveDistancesFrom[from];
    }

    countSteps(from, findNeighbours) {
        const distances = { [from]: 0 };
        const queue = [from];
        while (queue.length > 0) {
            const current = queue.shift();
            for (const next of findNeighbours(current)) {
                if (!(next in distances)) {
                    distances[next] = distances[current] + 1;
                    queue.push(next);
                }
            }
        }
        return distances;
    }

    distanceToNearest(from, cityKeys) {
        const distances = this.roadDistances(from);
        return Math.min(...cityKeys.map(key => distances[key]));
    }

    citiesWithin(from, roadCount) {
        const distances = this.roadDistances(from);
        return this.cities.map(city => city.key).filter(key => distances[key] <= roadCount);
    }

    hunterMoves(from, isNight) {
        if (isNight) {
            return this.citiesWithin(from, 1);
        }
        return [...new Set([...this.citiesWithin(from, 2), ...this.railNeighbours[from]])];
    }
}
