class CharacterCatalog {
    constructor() {
        const noPriestChips = { 'crucifix': 0, 'holy-water': 0 };
        const noHeavyWeapons = { 'pike': 0, 'axe': 0 };
        this.hunters = [
            { key: 'van-helsing', name: 'Van Helsing', maxHp: 10, chipCopies: noHeavyWeapons },
            { key: 'zdenek', name: 'Zdenek', maxHp: 24, chipCopies: { ...noPriestChips, 'silver-bullet': 0, 'hunter-dodge': 1 } },
            { key: 'holmwood', name: 'Lord Holmwood', maxHp: 20, chipCopies: { ...noPriestChips, ...noHeavyWeapons, 'silver-bullet': 2 } }
        ];
        this.vampire = { key: 'vampire', name: 'The Vampire', maxHp: 58, chipCopies: {} };
    }

    all() {
        return [...this.hunters, this.vampire];
    }

    preload(scene) {
        for (const character of this.all()) {
            scene.load.image(character.key, `resources/portraits/${character.key}.png`);
        }
    }

    preloadTokens(scene) {
        for (const character of this.all()) {
            scene.load.image(`${character.key}-token`, `resources/tokens/${character.key}.png`);
        }
    }

    preloadSmall(scene) {
        for (const character of this.all()) {
            scene.load.image(`${character.key}-small`, `resources/portraits/small/${character.key}.png`);
        }
    }
}
