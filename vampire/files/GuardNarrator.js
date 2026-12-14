class GuardNarrator extends FightNarrator {
    constructor(hunters) {
        super(hunters);
        this.opening = 'A zombie guards this city. It deals 1 damage per action to one hunter.';
        this.outcomes = {
            'guard-destroyed': 'THE ZOMBIE IS DESTROYED',
            'guard-stands': 'THE ZOMBIE STILL STANDS',
            'hunters-gone': 'NO HUNTERS LEFT IN THE FIGHT'
        };
    }

    vampireLine(report) {
        const targetNames = report.targets.map(key => this.hunters.find(hunter => hunter.key === key).name);
        return `The zombie attacks ${targetNames.join(', ')}. It loses ${report.vampireLoss} HP.`;
    }
}
