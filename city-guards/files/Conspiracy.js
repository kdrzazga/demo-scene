class Conspiracy {
    constructor(guards, dice, traitorKey, caseFile) {
        this.guards = guards;
        this.dice = dice;
        this.traitor = guards.find(guard => guard.key === traitorKey);
        this.fugitive = caseFile.released;
        this.isFugitiveFriendly = caseFile.isFriendly(caseFile.released);
        this.startingLevel = caseFile.hasRunOut ? 2 : 3;
        this.suspicion = new Suspicion(guards.filter(guard => guard !== this.traitor), this.startingLevel);
        this.difficulties = { stealButton: 14, laughOff: 12, hideTrace: 12, blame: 13, goAhead: 14, takeButton: 10, persuade: 13 };
        this.tracesToGoAhead = 2;
        this.playersSupplies = { healingPotion: 7, protectionScroll: 3 };
        Object.assign(this.traitor.supplies, this.playersSupplies);
        this.reunionDelays = [{ unit: 'day', most: 5 }, { unit: 'week', most: 3 }];
        this.robbedGuard = null;
        this.hasSewnButton = false;
        this.hasGoneAhead = false;
        this.isFugitiveWarned = false;
        this.hasPersuadedFugitive = false;
        this.isDuelWon = null;
        this.hasTakenButton = false;
        this.hasPaid = false;
    }

    dressTraitor(buttonState) {
        this.traitor.look = `${this.traitor.key}${buttonState}`;
    }

    rollReunion() {
        const { unit, most } = this.dice.pick(this.reunionDelays);
        const count = this.dice.roll(most);
        return `${count} ${unit}${count === 1 ? '' : 's'} later`;
    }

    endingAfterDeath() {
        return this.colleagues().length > 0 ? 'yourDeath' : 'sewersKeep';
    }

    isActive() {
        return this.traitor.isAlive();
    }

    colleagues() {
        return this.guards.filter(guard => guard !== this.traitor && guard.isAlive());
    }

    sharpestColleague() {
        return this.colleagues().reduce((sharpest, guard) => guard.perception() > sharpest.perception() ? guard : sharpest);
    }

    changeAll(amount) {
        return this.colleagues().map(guard => this.suspicion.change(guard, amount));
    }

    check(skill, act) {
        return this.dice.check(this.traitor.skills[skill], this.difficulties[act]);
    }

    rollUniforms() {
        const rollers = [this.traitor, ...this.colleagues()];
        const rolls = rollers.map(guard => ({ guard, natural: this.dice.roll(6) }));
        const stained = rolls.filter(({ guard, natural }) => guard !== this.traitor && natural === rolls[0].natural)
            .map(({ guard }) => guard);
        return { rolls, stained, changes: stained.map(guard => this.suspicion.change(guard, -1)) };
    }

    sewButton() {
        this.hasSewnButton = true;
        this.dressTraitor('Resewn');
        const sharpest = this.sharpestColleague();
        return { check: null, changes: this.colleagues().map(guard => this.suspicion.change(guard, guard === sharpest ? 1 : -1)) };
    }

    stealButton(victim) {
        const check = this.check('sleightOfHand', 'stealButton');
        if (check.isSuccess) {
            this.robbedGuard = victim;
            victim.look = `${victim.key}Unbuttoned`;
            this.dressTraitor('');
        }
        return { check, changes: check.isSuccess ? [] : this.changeAll(2) };
    }

    laughOff() {
        const check = this.check('deception', 'laughOff');
        return { check, changes: this.changeAll(check.isSuccess ? -1 : 1) };
    }

    hideTrace() {
        const check = this.check('sleightOfHand', 'hideTrace');
        return { check, changes: check.isSuccess ? [] : [this.suspicion.change(this.sharpestColleague(), 2)] };
    }

    blame(listener) {
        const check = this.check('deception', 'blame');
        return { check, changes: [this.suspicion.change(listener, check.isSuccess ? -1 : 1)] };
    }

    canGoAhead(traces) {
        return !this.hasGoneAhead && traces >= this.tracesToGoAhead;
    }

    goAhead() {
        this.hasGoneAhead = true;
        const check = this.check('stealth', 'goAhead');
        return { check, changes: check.isSuccess ? [] : this.changeAll(2) };
    }

    takeButton() {
        const check = this.check('sleightOfHand', 'takeButton');
        this.hasTakenButton = check.isSuccess;
        if (check.isSuccess) this.dressTraitor('');
        return check;
    }

    persuadeFugitive() {
        const check = this.check('deception', 'persuade');
        this.hasPersuadedFugitive = check.isSuccess;
        return { check, changes: check.isSuccess ? [] : this.changeAll(1) };
    }

    noticeHoldingBack(witnesses) {
        return witnesses.filter(({ guard }) => guard.isAlive()).map(({ guard }) => this.suspicion.change(guard, 1));
    }
}
