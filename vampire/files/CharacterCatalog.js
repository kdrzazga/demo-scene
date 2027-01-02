class CharacterCatalog {
    constructor(ruleset = new Ruleset('new'), hunterKeys = ['van-helsing', 'zdenek', 'holmwood']) {
        const noPriestChips = { 'crucifix': 0, 'holy-water': 0 };
        const noHeavyWeapons = { 'pike': 0, 'axe': 0 };
        const gentlemanChips = { ...noPriestChips, ...noHeavyWeapons, 'silver-bullet': 2 };
        this.allHunters = [
            { key: 'van-helsing', name: 'Van Helsing', maxHp: ruleset.hunterHp['van-helsing'], chipCopies: noHeavyWeapons },
            { key: 'zdenek', name: 'Zdenek', maxHp: ruleset.hunterHp['zdenek'], chipCopies: { ...noPriestChips, 'silver-bullet': 0, 'hunter-dodge': 1 } },
            { key: 'holmwood', name: 'Lord Holmwood', maxHp: ruleset.hunterHp['holmwood'], chipCopies: gentlemanChips },
            { key: 'zagloba', name: 'Onufry Zagłoba', maxHp: ruleset.hunterHp['zagloba'], chipCopies: gentlemanChips, traits: { feastChance: 0.2, ignoresFalseTrails: true } },
            { key: 'assassin', name: 'The Assassin', maxHp: ruleset.hunterHp['assassin'], chipCopies: { ...gentlemanChips, 'sneak-attack': 1 }, traits: { nightRoads: 2, evadesFirstHit: true } }
        ];
        this.hunters = hunterKeys.map(key => this.allHunters.find(hunter => hunter.key === key));
        this.vampire = { key: 'vampire', name: 'The Vampire', maxHp: ruleset.vampireHp, chipCopies: {} };
    }

    all() {
        return [...this.hunters, this.vampire];
    }

    everyone() {
        return [...this.allHunters, this.vampire];
    }

    preload(scene) {
        for (const character of this.everyone()) {
            scene.load.image(character.key, `resources/portraits/${character.key}.png`);
        }
    }

    preloadTokens(scene) {
        for (const character of this.everyone()) {
            scene.load.image(`${character.key}-token`, `resources/tokens/${character.key}.png`);
        }
    }

    preloadSmall(scene) {
        for (const character of this.everyone()) {
            scene.load.image(`${character.key}-small`, `resources/portraits/small/${character.key}.png`);
        }
    }
}
