class MapCatalog {
    constructor() {
        this.maps = [new ClassicMap(), new PolandMap(), new BlackSeaMap()];
    }

    names() {
        return Object.fromEntries(this.maps.map(map => [map.key, map.name]));
    }

    find(key) {
        return this.maps.find(map => map.key === key);
    }

    preload(scene) {
        for (const map of this.maps) {
            scene.load.image(map.textureKey, map.picture);
        }
    }
}
