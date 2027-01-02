class FightMatrix {
    constructor(ruleset = new Ruleset('new')) {
        this.nightColumns = ['strength', 'claw', 'teeth', 'wolves', 'rats', 'bats', 'fog', 'vampire-dodge', 'vampire-escape'];
        this.dayColumns = ['strength', 'claw', 'teeth', 'wolves', 'rats', 'bats', 'vampire-dodge', 'vampire-escape'];
        this.nightRows = {
            'crucifix': '1/4 2/2 3/0 1/2 1/1 1/1 2/0 0/0 0/0:leaves',
            'peg': '4/4 4/3 3/3 2/2 2/1 1/2 1/1 0/0 0/0:leaves',
            'silver-bullet': '3/4 3/3 1/4 4/1 0/2 1/2 1/1 1/0 1/0:leaves',
            'holy-water': '2/4 2/3 2/3 2/2 3/1 3/0 2/1 1/0 2/0:blocked',
            'hunter-dodge': '0/0 0/1 0/1 0/1 0/1 0/2 0/1 0/0 0/0:leaves',
            'hunter-escape': '0/2:leaves 0/2:leaves 0/2:leaves 0/2:blocked 0/1:leaves 0/1:blocked 0/1:blocked 0/0:leaves 0/0:leaves',
            'knife': '1/4 1/3 2/3 1/2 2/1 0/2 0/1 2/0 0/0:leaves',
            'sword': '2/3 2/2 2/3 3/1 3/1 0/2 1/1 0/0 0/0:leaves',
            'pike': '3/2 2/2 2/3 3/1 0/2 0/2 0/1 0/0 0/0:leaves',
            'axe': '4/4 3/4 3/4 3/2 2/1 0/2 0/1 0/0 0/0:leaves',
            'sneak-attack': '5/2 5/1 5/2 5/1 5/1 5/1 5/1 5/0 5/0:leaves'
        };
        this.dayRows = {
            'crucifix': '2/2 2/1 3/0 1/2 1/1 2/0 1/0 1/0:blocked',
            'peg': '4/3 4/2 3/2 2/1 2/1 2/1 0/0 1/0:leaves',
            'silver-bullet': '3/3 3/2 1/3 4/0 0/1 1/1 1/0 2/0:leaves',
            'holy-water': '2/3 2/2 2/2 2/1 3/1 4/0 1/0 2/0:blocked',
            'hunter-dodge': '0/0 0/1 0/1 0/1 0/1 0/1 0/0 0/0:leaves',
            'hunter-escape': '0/1:leaves 0/1:leaves 0/1:leaves 0/2:blocked 0/1:leaves 0/1:leaves 0/0:leaves 0/0:leaves',
            'knife': '2/3 1/2 2/2 1/1 2/1 1/1 2/0 1/0:leaves',
            'sword': '3/2 3/1 3/2 3/1 3/1 1/1 0/0 1/0:leaves',
            'pike': '3/1 3/1 2/2 4/1 0/2 0/1 0/0 1/0:leaves',
            'axe': '4/3 4/2 4/3 3/1 2/1 1/1 0/0 1/0:leaves',
            'sneak-attack': '5/2 5/1 5/2 5/1 5/1 5/1 5/0 5/0:leaves'
        };
        this.fixedVampireLoss = ruleset.fixedVampireLoss;
        this.vampireLossMultipliers = ruleset.vampireLossMultipliers;
        this.scareColumn = 'scare';
        this.scareLossesLike = 'claw';
        this.night = this.parse(this.nightColumns, this.nightRows);
        this.day = this.parse(this.dayColumns, this.dayRows);
    }

    parse(columns, rows) {
        const table = {};
        for (const [hunterChip, row] of Object.entries(rows)) {
            table[hunterChip] = {};
            row.split(' ').forEach((cell, index) => {
                const [losses, escape] = cell.split(':');
                const [listedLoss, hunterLoss] = losses.split('/').map(Number);
                const multipliedLoss = listedLoss * (this.vampireLossMultipliers[hunterChip] ?? 1);
                const vampireLoss = listedLoss > 0 && hunterChip in this.fixedVampireLoss ? this.fixedVampireLoss[hunterChip] : multipliedLoss;
                table[hunterChip][columns[index]] = { vampireLoss, hunterLoss, escapeBlocked: escape === 'blocked' };
            });
            table[hunterChip][this.scareColumn] = { vampireLoss: table[hunterChip][this.scareLossesLike].vampireLoss, hunterLoss: 0, escapeBlocked: false };
        }
        return table;
    }

    lookup(isNight, hunterChip, vampireChip) {
        return (isNight ? this.night : this.day)[hunterChip][vampireChip];
    }
}
