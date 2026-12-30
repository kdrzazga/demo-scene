class BattleScene extends PartyScene {
    constructor(key = 'BattleScene') {
        super(key);
        this.arrangingPrompt = 'Monsters! Click a mercenary to change rows.';
        this.victoryText = 'The chamber is clear';
        this.mood = 'battle';
        this.disgustedRemarks = ['Ugh!', 'Yuck!', 'Disgusting!', 'I feel sick...', 'By all the gods...'];
    }

    create() {
        this.expedition = this.currentExpedition();
        this.battle = this.createBattle();
        this.selectedChoice = null;
        this.hasFeasted = false;
        this.createStage(this.battle.monsters, new TurnOrderBar(this, 26, 1280));
        this.hangStalactite();
        this.openFight();
    }

    hangStalactite() {
        const monster = this.battle.chamber.monsterUnderStalactite();
        if (!monster) return;
        this.stalactiteView = new StalactiteView(this, this.views.get(monster).container.x);
        this.rollLog.add('A cracked stalactite hangs over the monsters. Only Lovelas could hit it.');
    }

    createBattle() {
        const chamber = this.expedition.chamber;
        return new Battle(this.expedition.livingHeroes(), chamber.livingMonsters(), this.expedition.dice, chamber);
    }

    openFight() {
        this.offerArranging();
    }

    fighterInFocus() {
        return this.battle.order.length === 0 ? this.battle.heroes[0] : this.battle.currentFighter();
    }

    clickFighter(fighter) {
        if (this.phase === 'arranging') this.switchRow(fighter);
        else if (this.phase === 'choosing') this.chooseTarget(fighter);
        else this.hurryPlayback();
    }

    offerArranging() {
        this.phase = 'arranging';
        this.actionBar.show(this.arrangingPrompt, [
            { label: 'Begin the fight', onClick: () => this.playEvents(() => this.battle.start()) },
            ...this.corkChoices(() => this.offerArranging())
        ]);
        this.showInPanel(this.fighterInFocus());
    }

    async playEvents(takeAction) {
        this.startPlaying();
        for (const event of takeAction()) await this.animator.play(event);
        while (!this.battle.outcome && !this.battle.currentFighter().isHero) {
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
        this.closeScrolls();
    }

    closeScrolls() {
        this.isReadingScrolls = false;
        this.select(this.choices.find(choice => choice.isAttack) ?? null);
    }

    openScrolls() {
        this.isReadingScrolls = true;
        this.select(null);
    }

    weaponChoice(weapon) {
        const attacksLeft = this.battle.weaponInUse ? this.battle.attacksLeft : weapon.attacks;
        return {
            label: attacksLeft > 1 ? `${weapon.name} (${attacksLeft} attacks)` : weapon.name,
            isAttack: true,
            group: null,
            isHostile: true,
            targets: this.battle.targetsFor(this.battle.currentFighter(), weapon),
            act: target => this.battle.attack(weapon, target)
        };
    }

    abilityChoice(ability) {
        return {
            label: `${ability.label} (${ability.uses})`,
            isAttack: false,
            group: ability.group,
            isHostile: ability.isHostile,
            hasFixedTarget: ability.hasFixedTarget,
            hitsAll: ability.key.startsWith('bomb'),
            targets: ability.targets,
            act: target => this.battle.useAbility(ability.key, target)
        };
    }

    select(choice) {
        this.selectedChoice = choice;
        this.markTargets(choice?.targets ?? [], choice?.isHostile ? 0xf0705a : 0x9ed18a);
        this.showChoices();
    }

    showChoices() {
        const isScroll = choice => choice.group === 'scroll';
        const buttons = this.choices.filter(choice => isScroll(choice) === this.isReadingScrolls).map(choice => ({
            label: choice.label,
            isSelected: choice === this.selectedChoice,
            onClick: () => this.pressChoice(choice)
        }));
        if (this.isReadingScrolls) {
            buttons.push({ label: 'Back', onClick: () => this.closeScrolls() });
            this.actionBar.show(this.promptFor(this.selectedChoice), buttons);
            return;
        }
        if (this.choices.some(isScroll)) buttons.push({ label: 'Scrolls', onClick: () => this.openScrolls() });
        if (this.battle.canDefend()) {
            buttons.push({ label: 'Defend', onClick: () => this.playEvents(() => this.battle.defend()) });
        } else {
            buttons.push({ label: 'End turn', onClick: () => this.playEvents(() => this.battle.endTurn()) });
        }
        this.actionBar.show(this.promptFor(this.selectedChoice), buttons);
    }

    promptFor(choice) {
        const fighter = this.battle.currentFighter();
        const name = this.battle.isInFrontRow(fighter) && this.battle.isBlocked(fighter) ? `${fighter.name} (no room for melee)` : fighter.name;
        if (!choice) return `${name}: choose an action`;
        if (choice.hitsAll) return `${name}: click any marked enemy, all get hit`;
        return choice.isHostile ? `${name}: click an enemy` : `${name}: click who receives it`;
    }

    pressChoice(choice) {
        const actor = this.battle.currentFighter();
        const affectsOnlyActor = !choice.isAttack && choice.targets.length === 1 && choice.targets[0] === actor;
        if (affectsOnlyActor || choice.hasFixedTarget) this.playEvents(() => choice.act(choice.targets[0]));
        else this.select(choice);
    }

    chooseTarget(fighter) {
        const choice = this.selectedChoice;
        if (choice && choice.targets.includes(fighter)) this.playEvents(() => choice.act(fighter));
    }

    showOutcome() {
        const isWon = this.battle.outcome === 'victory';
        const rewarded = this.expedition.endBattle(isWon);
        if (rewarded) this.showHonorableBonus(rewarded);
        if (isWon) this.showVictory();
        else this.showDefeat();
    }

    showHonorableBonus(hero) {
        this.rollLog.add(`Honorable fight bonus! ${hero.name} now has strength ${hero.strength}.`);
        this.views.get(hero).floatText('+3 strength', new TextStyles().gold);
        this.soundBoard.play('heal');
        this.showInPanel(hero);
    }

    showVictory() {
        this.showBanner(this.victoryText, new TextStyles().gold);
        this.offerLeaving(this.describeSurvivors());
    }

    offerLeaving(prompt) {
        this.phase = 'finished';
        this.actionBar.show(prompt, [
            { label: 'Continue', onClick: () => this.leaveBattlefield() },
            ...this.feastChoices()
        ]);
    }

    feastChoices() {
        const feaster = this.expedition.hungryFeaster();
        const corpses = this.expedition.edibleAmong(this.battle.fallen());
        if (this.hasFeasted || !feaster || corpses.length === 0) return [];
        return [{
            label: `Feast on corpses (1d4+${corpses.length} HP)`,
            onClick: () => this.playFeast(feaster, corpses)
        }];
    }

    async playFeast(feaster, corpses) {
        this.startPlaying();
        this.hasFeasted = true;
        const { natural, amount } = this.expedition.feast(feaster, corpses);
        this.soundBoard.play('chew');
        await this.animator.rollDice({
            title: `${feaster.name} feasts`, sides: 4, rolls: [natural], natural,
            verdict: `${natural} + ${corpses.length} for the fallen`, isGood: true
        });
        await this.animator.play({
            type: 'heal', user: feaster, target: feaster, label: 'Feast on corpses', amount, hpAfter: feaster.hp
        });
        this.showInPanel(feaster);
        this.offerLeaving(await this.playDisgust(feaster));
    }

    async playDisgust(feaster) {
        const witnesses = this.expedition.witnessesOf(feaster);
        const message = witnesses.length > 1 ? 'The others feel disgusted.' : `${witnesses[0]?.name ?? 'No one'} feels disgusted.`;
        const remarks = Phaser.Utils.Array.Shuffle([...this.disgustedRemarks]);
        this.rollLog.add(message);
        this.soundBoard.play('retch');
        witnesses.forEach((witness, index) => {
            const view = this.views.get(witness);
            view.recoil();
            view.floatText(remarks[index % remarks.length], new TextStyles().green);
        });
        await this.animator.wait(1100);
        return message;
    }

    leaveBattlefield() {
        this.scene.start('ChamberScene', {});
    }
}
