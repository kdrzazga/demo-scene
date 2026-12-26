class Formation {
    constructor(fighters) {
        this.fighters = fighters;
        this.fieldHeight = 210;
        this.widestStep = 120;
        this.levelTolerance = 1;
        this.step = Math.min(this.widestStep, this.fieldHeight / Math.max(1, fighters.length - 1));
        this.top = (this.fieldHeight - this.step * (fighters.length - 1)) / 2;
    }

    heightOf(fighter) {
        return this.top + this.fighters.indexOf(fighter) * this.step;
    }

    isBehind(fighter) {
        return !fighter.isGuard && this.fighters.indexOf(fighter) % 2 === 1;
    }

    blockersOf(fighter) {
        const place = this.fighters.indexOf(fighter);
        const isBlocking = neighbour => this.isBehind(fighter) && Boolean(neighbour?.isAlive());
        return { above: isBlocking(this.fighters[place - 1]), below: isBlocking(this.fighters[place + 1]) };
    }

    isBlocked(fighter) {
        const { above, below } = this.blockersOf(fighter);
        return above && below;
    }

    reachableFor(attacker, targets, opposing) {
        const { above, below } = this.blockersOf(attacker);
        if (above && below) return [];
        if (!above && !below) return targets;
        const height = this.heightOf(attacker);
        const onOpenSide = targets.filter(target => above
            ? opposing.heightOf(target) >= height - this.levelTolerance
            : opposing.heightOf(target) <= height + this.levelTolerance);
        return onOpenSide.length > 0 ? onOpenSide : this.outermostOf(targets, opposing, above);
    }

    outermostOf(targets, opposing, isLowest) {
        const ordered = [...targets].sort((first, second) => opposing.heightOf(first) - opposing.heightOf(second));
        return isLowest ? ordered.slice(-1) : ordered.slice(0, 1);
    }
}
