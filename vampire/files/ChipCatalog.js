class ChipCatalog {
    constructor(ruleset = new Ruleset('new')) {
        this.hunterChips = [
            { key: 'crucifix', name: 'Crucifix', copies: 1, description: 'Van Helsing only. Stops teeth completely. By day it stops the vampire from escaping.' },
            { key: 'peg', name: 'Peg', copies: 1, description: 'Strong all round. By day, 2% chance to kill him at once if he plays strength.' },
            { key: 'silver-bullet', name: 'Silver bullet', copies: 1, description: 'Not for Zdenek. Best against wolves. Poor against teeth and rats.' },
            { key: 'holy-water', name: 'Holy water', copies: 1, description: 'Van Helsing only. Best against bats and rats. Stops the vampire from escaping.' },
            { key: 'hunter-dodge', name: 'Dodge', copies: 3, description: 'Avoids most damage, but deals none.' },
            { key: 'hunter-escape', name: 'Escape', copies: 1, description: 'Leaves the fight. Wolves can block it, and at night bats and fog too.' }
        ];
        this.weaponChips = [
            { key: 'knife', name: 'Knife', copies: 4, description: 'Hits a dodging vampire. Deals 1 damage to a zombie.' },
            { key: 'sword', name: 'Sword', copies: 3, description: 'Good against wolves and rats. Kills up to two zombies.' },
            { key: 'pike', name: 'Pike', copies: 2, description: 'Zdenek only. Reaches past a zombie and hits the vampire.' },
            { key: 'axe', name: 'Axe', copies: 2, description: 'Zdenek only. Heavy but risky. Kills a zombie and still wounds the vampire for 1.' },
            { key: 'sneak-attack', name: 'Sneak attack', copies: 0, description: 'The Assassin only. Cannot be blocked: no zombie, dodge, scare or escape saves the vampire from it.' }
        ];
        this.vampireChips = [
            { key: 'strength', name: 'Strength', copies: 1, targets: 1, description: 'One target. His hardest blow.' },
            { key: 'claw', name: 'Claw', copies: 4, targets: 1, description: 'One target. A reliable wound.' },
            { key: 'teeth', name: 'Teeth', copies: 3, targets: 1, description: ruleset.bitesBleed ? 'One target. If he draws blood, he heals 2 and the hunter bleeds after the fight.' : 'One target. Heals him by 2 if he draws blood.' },
            { key: 'wolves', name: 'Wolves', copies: 1, targets: 2, description: 'Two targets. They block an escape.' },
            { key: 'rats', name: 'Rats', copies: 1, targets: 2, description: `Two targets. The bitten miss their next ${ruleset.slowHealing ? 'healing' : 'regeneration'}.` },
            { key: 'bats', name: 'Bats', copies: 1, targets: 3, description: 'Hits everyone.' },
            { key: 'fog', name: 'Fog', copies: 1, targets: 3, description: 'Hits everyone, only at night. An escape right after it cannot be blocked.' },
            { key: 'scare', name: 'Scare', copies: 2, targets: 1, description: 'One target. Drives that hunter out of the fight. Only against 2 or more hunters. Twice per fight, in 3 fights per game.' },
            { key: 'vampire-dodge', name: 'Dodge', copies: 3, targets: 0, description: 'Avoids most damage.' },
            { key: 'vampire-escape', name: 'Escape', copies: 1, targets: 0, description: 'He leaves the fight unless someone blocks him.' }
        ];
        this.vampireChips = this.vampireChips.filter(chip => ruleset.hasScare || chip.key !== 'scare');
        this.hunterBack = { key: 'hunter-back', name: 'Hidden', description: '' };
        this.vampireBack = { key: 'vampire-back', name: 'Hidden', description: 'His choice is made. You will see it when its action is played.' };
        this.zombie = { key: 'zombie', name: 'Zombie', description: 'Next to the vampire, it stops the chip of one hunter. As a guard, it deals 1 damage per action to one hunter.' };
    }

    all() {
        return [...this.hunterChips, ...this.weaponChips, ...this.vampireChips, this.hunterBack, this.vampireBack, this.zombie];
    }

    chipsFor(hunter) {
        return [...this.hunterChips, ...this.weaponChips]
            .map(chip => ({ ...chip, copies: (hunter.chipCopies[chip.key] ?? chip.copies) - (hunter.stolenChips?.[chip.key] ?? 0) }))
            .filter(chip => chip.copies > 0);
    }

    find(key) {
        return this.all().find(chip => chip.key === key);
    }

    preload(scene) {
        for (const chip of this.all()) {
            scene.load.image(chip.key, `resources/chips/${chip.key}.png`);
        }
    }
}
