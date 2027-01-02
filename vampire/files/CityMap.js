class CityMap {
    constructor(design) {
        this.key = design.key;
        this.name = design.name;
        this.picture = design.picture;
        this.textureKey = `map-${design.key}`;
        this.description = design.description;
        this.startCities = design.startCities;
        this.startDistance = design.startDistance;
        this.lureRange = design.lureRange;
        this.garlicNeighbours = design.garlicNeighbours ?? null;
        this.victimsWithoutGarlic = design.victimsWithoutGarlic ?? 0;
        this.seaNames = design.seaNames;
        this.regions = design.regions;
        this.cities = design.cities;
        this.roads = this.parseLinks(design.roads);
        this.railways = this.parseLinks(design.railways ?? []);
        this.seaRoutes = this.parseLinks(design.seaRoutes ?? []);
        this.roadBends = design.roadBends ?? {};
        this.railwayBends = design.railwayBends ?? {};
        this.seaBends = design.seaBends ?? {};
        this.roadDistancesFrom = {};
        this.dayMoveDistancesFrom = {};
        this.citiesByKey = Object.fromEntries(this.cities.map(city => [city.key, city]));
        this.roadNeighbours = this.collectNeighbours(this.roads);
        this.railNeighbours = this.collectNeighbours(this.railways);
        this.seaNeighbours = this.collectNeighbours(this.seaRoutes);
    }

    hunterKeys() {
        return Object.keys(this.startCities);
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

    isPort(cityKey) {
        return this.seaNeighbours[cityKey].length > 0;
    }

    hunterMoves(from, isNight, nightRoads = 1) {
        if (isNight) {
            return this.citiesWithin(from, nightRoads);
        }
        return [...new Set([...this.citiesWithin(from, 2), ...this.railNeighbours[from], ...this.seaNeighbours[from]])];
    }
}
