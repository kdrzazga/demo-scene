class FightNarrator {
    constructor(hunters) {
        this.hunters = hunters;
        this.chipCatalog = new ChipCatalog();
        this.opening = 'The vampire has chosen his three chips.';
        this.outcomes = {
            'vampire-killed': 'THE VAMPIRE IS DEAD',
            'vampire-escaped': 'THE VAMPIRE ESCAPED',
            'hunters-gone': 'NO HUNTERS LEFT IN THE FIGHT',
            'time-up': 'BOTH CLASHES ARE OVER'
        };
    }

    describe(report) {
        const lines = [this.vampireLine(report), ...report.hunterResults.map(result => this.hunterLine(result))];
        if (report.staked) {
            lines.push('The peg went straight through his heart!');
        }
        if (report.healing > 0) {
            lines.push(`He drinks blood and regains ${report.healing} HP.`);
        }
        if (report.zombiesKilled > 0) {
            lines.push(`Zombies destroyed: ${report.zombiesKilled}.`);
        }
        if (report.escapeBlockers.length > 0) {
            lines.push(`His escape was blocked by ${report.escapeBlockers.map(hunter => hunter.name).join(' and ')}.`);
        }
        return lines;
    }

    vampireLine(report) {
        const targetNames = report.targets.map(key => this.hunters.find(hunter => hunter.key === key).name);
        const aim = targetNames.length > 0 ? ` at ${targetNames.join(', ')}` : '';
        return `Vampire: ${this.chipCatalog.find(report.vampireChip).name}${aim}. He loses ${report.vampireLoss} HP.`;
    }

    hunterLine(result) {
        const parts = [`${result.hunter.name}: ${this.chipCatalog.find(result.chip).name}`];
        if (result.scared) {
            parts.push('flees in terror');
        }
        if (result.zombie) {
            parts.push('stopped by a zombie');
        }
        if (result.hunterLoss > 0) {
            parts.push(`loses ${result.hunterLoss} HP`);
        }
        if (result.infected) {
            parts.push('infected');
        }
        if (result.bitten) {
            parts.push('bitten');
        }
        if (result.knockedOut) {
            parts.push('is dead');
        } else if (result.fled && !result.scared) {
            parts.push('gets away');
        } else if (result.fleeBlocked) {
            parts.push('cannot get away');
        }
        return `${parts.join(', ')}.`;
    }

    describeOutcome(outcome) {
        return this.outcomes[outcome];
    }
}
