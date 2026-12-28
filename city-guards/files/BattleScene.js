class BattleScene extends SquadScene {
    constructor(key = 'BattleScene') {
        super(key);
        this.victoryText = 'The sewer is quiet';
        this.defeatText = 'The guards are dead';
        this.retreatText = 'The squad runs';
        this.accusationText = '';
        this.continueLabel = 'Fight again';
        this.mood = 'fight';
    }

    create() {
        this.battle = this.createBattle();
        this.selectedChoice = null;
        this.phase = 'waiting';
        this.createStage();
        this.showFighters(this.battle.guards, this.battle.monsters);
        this.ambience = new Ambience(this, new SoundBoard(this));
        this.ambience.start(this.mood);
        this.offerArranging();
    }

    createStage() {
        this.prepareStage({ seed: `sewer-${Phaser.Math.Between(1, 100000)}` });
    }

    fighterInFocus() {
        return this.battle.order.length === 0 ? this.battle.guards[0] : this.battle.currentFighter();
    }

    clickFighter(fighter) {
        if (this.phase === 'arranging') this.switchRow(fighter);
        else if (this.phase === 'choosing') this.chooseTarget(fighter);
        else this.hurryPlayback();
    }

    offerArranging() {
        this.phase = 'arranging';
        const wearers = this.battle.livingGuards().filter(guard => guard.canRepelMagic());
        const buttons = [{ label: 'Begin the fight', onClick: () => this.playEvents(() => this.battle.start()) }];
        buttons.push(...wearers.map(wearer => ({
            label: `Amulet: ${wearer.name} (${wearer.amulet.describe()})`, onClick: () => this.passAmulet(wearer)
        })));
        const amuletHint = wearers.length > 0 ? ' Click the amulet to pass it on.' : '';
        this.actionBar.show(`Click a guard to change rows.${amuletHint}`, buttons);
        this.showInPanel(wearers[0] ?? this.fighterInFocus());
    }

    passAmulet(wearer) {
        const guards = this.battle.livingGuards();
        const receiver = guards[(guards.indexOf(wearer) + 1) % guards.length];
        [wearer.amulet, receiver.amulet] = [receiver.amulet, wearer.amulet];
        this.views.forEach(view => view.showEffects());
        this.offerArranging();
    }

    async playEvents(takeAction) {
        this.phase = 'playing';
        this.clearTargets();
        this.actionBar.clear();
        this.animator.resetPace();
        for (const event of takeAction()) await this.animator.play(event);
        while (!this.battle.outcome && !this.battle.currentFighter().isGuard) {
            this.showInPanel(this.battle.currentFighter());
            for (const event of this.battle.playMonsterTurn()) await this.animator.play(event);
        }
        if (this.battle.outcome) this.showOutcome();
        else this.offerActions();
    }

    offerActions() {
        this.phase = 'choosing';
        this.showInPanel(this.battle.currentFighter());
        this.choices = [
            ...this.battle.availableWeapons().map(weapon => this.weaponChoice(weapon)),
            ...this.battle.availableAbilities().map(ability => this.abilityChoice(ability))
        ];
        this.select(this.choices.find(choice => choice.isHostile) ?? null);
    }

    weaponChoice(weapon) {
        const attacksLeft = this.battle.weaponInUse ? this.battle.attacksLeft : weapon.attacks;
        return {
            label: attacksLeft > 1 ? `${weapon.name} (${attacksLeft} attacks)` : weapon.name,
            isHostile: true,
            targets: this.battle.targetsFor(this.battle.currentFighter(), weapon),
            act: target => this.battle.attack(weapon, target)
        };
    }

    abilityChoice(ability) {
        return {
            label: `${ability.label} (${ability.uses})`,
            isHostile: Boolean(ability.isArea),
            areaAround: ability.isArea ? target => this.battle.areaAttacks.areaFor(ability.key, target) : null,
            targets: ability.targets,
            act: target => this.battle.useAbility(ability.key, target)
        };
    }

    showInPanel(fighter) {
        super.showInPanel(fighter);
        if (this.phase === 'choosing' && this.selectedChoice?.areaAround) this.previewArea(this.selectedChoice, fighter);
    }

    previewArea(choice, fighter) {
        const isAimed = choice.targets.includes(fighter);
        this.markTargets(isAimed ? choice.areaAround(fighter) : choice.targets, this.enemyMarker);
    }

    select(choice) {
        this.selectedChoice = choice;
        this.markTargets(choice?.targets ?? [], choice?.isHostile ? this.enemyMarker : this.friendMarker);
        this.showChoices();
    }

    showChoices() {
        const buttons = this.choices.map(choice => ({
            label: choice.label,
            isSelected: choice === this.selectedChoice,
            onClick: () => this.pressChoice(choice)
        }));
        buttons.push(this.battle.canDefend()
            ? { label: 'Defend', onClick: () => this.playEvents(() => this.battle.defend()) }
            : { label: 'End turn', onClick: () => this.playEvents(() => this.battle.endTurn()) });
        if (this.battle.canHoldBack()) buttons.push({ label: 'Hold back', onClick: () => this.playEvents(() => this.battle.holdBack()) });
        const briber = this.battle.bribingMonster();
        if (briber) buttons.push({ label: `Take the bribe (${this.battle.bribeFormula} silver)`, onClick: () => this.playEvents(() => this.battle.takeBribe()) });
        if (this.battle.canRetreat()) buttons.push({ label: 'Retreat', onClick: () => this.playEvents(() => this.battle.retreat()) });
        const prompt = briber ? `${briber.name} begs and offers silver` : this.promptFor(this.selectedChoice);
        this.actionBar.show(prompt, buttons);
    }

    promptFor(choice) {
        const { name } = this.battle.currentFighter();
        if (!choice) return `${name}: choose an action`;
        if (choice.areaAround) return `${name}: point at an enemy to see the area, click to attack`;
        return choice.isHostile ? `${name}: click an enemy` : `${name}: click who receives it`;
    }

    pressChoice(choice) {
        const affectsOnlyActor = !choice.isHostile && choice.targets.length === 1 && choice.targets[0] === this.battle.currentFighter();
        if (affectsOnlyActor) this.playEvents(() => choice.act(choice.targets[0]));
        else this.select(choice);
    }

    chooseTarget(fighter) {
        const choice = this.selectedChoice;
        if (choice?.targets.includes(fighter)) this.playEvents(() => choice.act(fighter));
    }

    showOutcome() {
        const styles = new TextStyles();
        const announcements = {
            victory: [this.victoryText, styles.gold],
            defeat: [this.defeatText, styles.red],
            retreat: [this.retreatText, styles.pale],
            accusation: [this.accusationText, styles.gold]
        };
        this.phase = 'finished';
        this.ambience.stop();
        this.announce(...announcements[this.battle.outcome]);
        this.actionBar.show(`Guards standing: ${this.battle.livingGuards().length} of ${this.battle.guards.length}`,
            [{ label: this.continueLabel, onClick: () => this.leaveBattlefield() }]);
    }
}
