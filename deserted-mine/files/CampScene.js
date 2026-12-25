class CampScene extends PartyScene {
    constructor(key) {
        super(key);
        this.pickColor = 0x9ed18a;
        this.pick = null;
    }

    fighterInFocus() {
        return this.expedition.livingHeroes()[0] ?? this.fighters[0];
    }

    clickFighter(fighter) {
        if (this.phase === 'picking') this.pickFighter(fighter);
        else if (this.phase === 'choosing') this.switchRow(fighter);
        else this.hurryPlayback();
    }

    async perform(action) {
        this.startPlaying();
        const hasLeft = await action();
        if (hasLeft) return;
        this.refreshPurse();
        if (!this.pick) this.offerActions();
    }

    openChoosing() {
        this.phase = 'choosing';
        this.clearTargets();
        this.showInPanel(this.fighterInFocus());
    }

    async rollSmallDie(title, sides, natural, verdict, isGood) {
        await this.animator.rollDice({ title, sides, rolls: [natural], natural, verdict, isGood });
        this.rollLog.add(`${title} d${sides}: ${natural}. ${verdict}`);
        await this.animator.wait(350);
    }

    async rollCheck(title, check) {
        const verdict = this.animator.narrator.checkRoll(check);
        await this.animator.rollDice({ title, rolls: check.rolls, natural: check.natural, verdict, isGood: check.isSuccess });
        this.rollLog.add(`${title}: ${verdict}`);
        await this.animator.wait(350);
    }

    offerPicking(prompt, targets, act, isOptional = true) {
        this.phase = 'picking';
        this.pick = { targets, act };
        this.markTargets(targets, this.pickColor);
        this.actionBar.show(prompt, isOptional ? [{ label: 'Back', onClick: () => this.cancelPicking() }] : []);
    }

    cancelPicking() {
        this.pick = null;
        this.offerActions();
    }

    pickFighter(fighter) {
        if (!this.pick.targets.includes(fighter)) return;
        const act = this.pick.act;
        this.pick = null;
        this.perform(() => act(fighter));
    }

    supplyChoices() {
        const hasSupplies = this.expedition.healingOptions().length > 0 || this.expedition.vialCarriers().length > 0;
        return hasSupplies ? [{ label: 'Healing and vials', onClick: () => this.offerSupplies() }] : [];
    }

    offerSupplies() {
        this.phase = 'waiting';
        const choices = this.expedition.healingOptions().map(option => ({
            label: `${option.label} (${option.uses})`,
            onClick: () => this.offerPicking('Click who receives it.', option.targets, hero => this.playHealing(option, hero))
        }));
        if (this.expedition.vialCarriers().length > 0) {
            choices.push({ label: 'Dragon\'s blood', onClick: () => this.offerVials() });
        }
        choices.push({ label: 'Back', onClick: () => this.offerActions() });
        this.actionBar.show('What do you need?', choices);
    }

    async playHealing(option, target) {
        await this.animator.play(this.expedition.abilityBook.use(option.key, option.user, target));
        return false;
    }

    offerVials() {
        this.phase = 'waiting';
        const choices = this.expedition.vialCarriers().map(carrier => ({
            label: `${carrier.name}: ${carrier.describeVials()}`,
            onClick: () => this.offerVialsOf(carrier)
        }));
        this.actionBar.show('An open vial absorbs its carrier\'s next hits.', [
            ...choices,
            { label: 'Back', onClick: () => this.offerActions() }
        ]);
    }

    offerVialsOf(carrier) {
        this.actionBar.show(`${carrier.name}: ${carrier.describeVials()}`, [
            {
                label: carrier.areVialsOpen() ? 'Cork them' : 'Open them',
                onClick: () => {
                    carrier.toggleCorks();
                    this.offerVialsOf(carrier);
                }
            },
            { label: 'Pass one on', onClick: () => this.offerPassing(carrier) },
            { label: 'Back', onClick: () => this.offerVials() }
        ]);
    }

    offerPassing(giver) {
        const receivers = this.expedition.livingMercenaries().filter(hero => hero !== giver);
        this.offerPicking('Click who takes it.', receivers, receiver => {
            this.expedition.passVial(giver, receiver);
            this.rollLog.add(`${giver.name} passes a vial to ${receiver.name}.`);
        });
    }
}
