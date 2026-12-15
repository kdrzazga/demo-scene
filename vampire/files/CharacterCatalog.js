class CharacterCatalog {
    constructor(ruleset = new Ruleset('new')) {
        const noPriestChips = { 'crucifix': 0, 'holy-water': 0 };
        const noHeavyWeapons = { 'pike': 0, 'axe': 0 };
        this.hunters = [
            { key: 'van-helsing', name: 'Van Helsing', maxHp: ruleset.hunterHp['van-helsing'], chipCopies: noHeavyWeapons },
            { key: 'zdenek', name: 'Zdenek', maxHp: ruleset.hunterHp['zdenek'], chipCopies: { ...noPriestChips, 'silver-bullet': 0, 'hunter-dodge': 1 } },
            { key: 'holmwood', name: 'Lord Holmwood', maxHp: ruleset.hunterHp['holmwood'], chipCopies: { ...noPriestChips, ...noHeavyWeapons, 'silver-bullet': 2 } }
        ];
        this.vampire = { key: 'vampire', name: 'The Vampire', maxHp: ruleset.vampireHp, chipCopies: {} };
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
