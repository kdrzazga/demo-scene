class ChipCatalog {
    constructor() {
        this.hunterChips = [
            { key: 'crucifix', name: 'Crucifix', copies: 1, description: 'Stops teeth completely. By day it stops the vampire from escaping.' },
            { key: 'peg', name: 'Peg', copies: 1, description: 'Strong all round. By day, 2% chance to kill him at once if he plays strength.' },
            { key: 'silver-bullet', name: 'Silver bullet', copies: 1, description: 'Best against wolves. Poor against teeth and rats.' },
            { key: 'holy-water', name: 'Holy water', copies: 1, description: 'Best against bats and rats. Stops the vampire from escaping.' },
            { key: 'hunter-dodge', name: 'Dodge', copies: 3, description: 'Avoids most damage, but deals none.' },
            { key: 'hunter-escape', name: 'Escape', copies: 1, description: 'Leaves the fight. Wolves can block it, and at night bats and fog too.' }
        ];
        this.weaponChips = [
            { key: 'knife', name: 'Knife', copies: 4, description: 'Hits a dodging vampire. Deals 1 damage to a zombie.' },
            { key: 'sword', name: 'Sword', copies: 3, description: 'Good against wolves and rats. Kills up to two zombies.' },
            { key: 'pike', name: 'Pike', copies: 2, description: 'Reaches past a zombie and hits the vampire.' },
            { key: 'axe', name: 'Axe', copies: 2, description: 'Heavy but risky. Kills a zombie and still wounds the vampire for 1.' }
        ];
        this.vampireChips = [
            { key: 'strength', name: 'Strength', copies: 1, targets: 1, description: 'One target. His hardest blow.' },
            { key: 'claw', name: 'Claw', copies: 4, targets: 1, description: 'One target. A reliable wound.' },
            { key: 'teeth', name: 'Teeth', copies: 3, targets: 1, description: 'One target. Heals him by 2 if he draws blood.' },
            { key: 'wolves', name: 'Wolves', copies: 1, targets: 2, description: 'Two targets. They block an escape.' },
            { key: 'rats', name: 'Rats', copies: 1, targets: 2, description: 'Two targets. The bitten miss their next regeneration.' },
            { key: 'bats', name: 'Bats', copies: 1, targets: 3, description: 'Hits everyone.' },
            { key: 'fog', name: 'Fog', copies: 1, targets: 3, description: 'Hits everyone, only at night. An escape right after it cannot be blocked.' },
            { key: 'vampire-dodge', name: 'Dodge', copies: 3, targets: 0, description: 'Avoids most damage.' },
            { key: 'vampire-escape', name: 'Escape', copies: 1, targets: 0, description: 'He leaves the fight unless someone blocks him.' }
        ];
        this.hunterBack = { key: 'hunter-back', name: 'Hidden', description: '' };
        this.vampireBack = { key: 'vampire-back', name: 'Hidden', description: 'His choice is made. You will see it when its action is played.' };
        this.zombie = { key: 'zombie', name: 'Zombie', description: 'Stops the chip of the hunter it stands in front of.' };
    }

    all() {
        return [...this.hunterChips, ...this.weaponChips, ...this.vampireChips, this.hunterBack, this.vampireBack, this.zombie];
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
