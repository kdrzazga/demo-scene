class CharacterCatalog {
    constructor() {
        this.hunters = [
            { key: 'van-helsing', name: 'Van Helsing', maxHp: 10 },
            { key: 'seward', name: 'Dr. Seward', maxHp: 11 },
            { key: 'holmwood', name: 'Lord Holmwood', maxHp: 12 }
        ];
        this.vampire = { key: 'vampire', name: 'The Vampire', maxHp: 45 };
    }

    all() {
        return [...this.hunters, this.vampire];
    }

    preload(scene) {
        for (const character of this.all()) {
            scene.load.image(character.key, `resources/portraits/${character.key}.png`);
        }
    }

    preloadSmall(scene) {
        for (const character of this.all()) {
            scene.load.image(`${character.key}-small`, `resources/portraits/small/${character.key}.png`);
        }
    }
}
