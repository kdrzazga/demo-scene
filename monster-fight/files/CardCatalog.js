class CardCatalog {
    constructor() {
        this.entries = [
            { copies: 3, create: () => new TrapCard() },
            { copies: 2, create: () => new BlowCard() },
            { copies: 2, create: () => new PullCard('Blue pull', 'blue') },
            { copies: 2, create: () => new PullCard('Red pull', 'red') },
            { copies: 2, create: () => new BreakCard() },
            { copies: 2, create: () => new ExtraTurnCard() },
            { copies: 2, create: () => new TheftCard() },
            { copies: 2, create: () => new ShieldCard() },
            { copies: 2, create: () => new ExtraDieCard() },
            { copies: 2, create: () => new ClawsCard() }
        ];
    }

    createCards() {
        return this.entries.flatMap(({ copies, create }) => Array.from({ length: copies }, create));
    }
}
