class SewerScene extends SquadScene {
    constructor() {
        super('SewerScene');
        this.styles = new TextStyles();
        this.fugitiveX = 900;
        this.fugitiveY = 440;
        this.tunnelDistance = 950;
    }

    create(data) {
        this.conspiracy = this.registry.get('conspiracy');
        const isNewTrip = Boolean(data.isNewTrip) || !this.registry.has('sewers');
        if (isNewTrip) this.startTrip();
        this.sewers = this.registry.get('sewers');
        this.chamber = this.sewers.chamber;
        this.pick = null;
        this.progress = null;
        this.phase = 'waiting';
        this.prepareStage({ seed: `chamber-${this.chamber.number}`, shadeNumber: this.chamber.number, journal: this.sewers.journal });
        this.showFighters(this.sewers.livingGuards(), []);
        this.soundBoard = new SoundBoard(this);
        new Ambience(this, this.soundBoard).start('sewer');
        this.showProgress();
        this.showInPanel(this.fighterInFocus());
        if (data.isAfterDuel) this.perform(() => this.playAfterDuel());
        else if (isNewTrip || data.isArriving) this.perform(() => this.arrive());
        else this.offerActions();
    }

    startTrip() {
        const guards = this.conspiracy?.guards ?? new GuardCatalog().createSquad();
        const caseFile = this.registry.get('caseFile');
        if (caseFile.hasChased) guards[0].amulet = new Amulet();
        const sewers = new Sewers(guards, new Dice(), caseFile.released);
        sewers.enterNextChamber();
        this.registry.set('sewers', sewers);
    }

    showProgress() {
        const { traces, tracesNeeded, silver } = this.sewers;
        this.progress?.destroy();
        this.progress = this.add.text(640, 24, `Chamber ${this.chamber.number}     Traces: ${Math.min(traces, tracesNeeded)} of ${tracesNeeded}     Silver: ${silver}`,
            this.styles.make(20, this.styles.gold)).setOrigin(0.5);
    }

    fighterInFocus() {
        return this.shownGuards.find(guard => guard.isAlive()) ?? this.shownGuards[0];
    }

    clickFighter(fighter) {
        if (this.phase === 'choosing') this.switchRow(fighter);
        else if (this.phase === 'picking') this.pickGuard(fighter);
        else this.hurryPlayback();
    }

    async perform(action) {
        this.phase = 'playing';
        this.clearTargets();
        this.actionBar.clear();
        this.animator.resetPace();
        const hasLeft = await action();
        if (!hasLeft) this.offerActions();
    }

    async arrive() {
        this.rollLog.add(`Chamber ${this.chamber.number}.`);
        if (this.chamber.isHideout) return this.findHideout();
        if (this.chamber.monsterRoll === null) {
            this.rollLog.add('It has been quiet for too long. Something is waiting here.');
            await this.animator.wait(1100);
            return this.meetMonsters();
        }
        const hasMonsters = this.chamber.monsters.length > 0;
        await this.rollSmallDie('Monsters?', this.sewers.monsterDie, this.chamber.monsterRoll, hasMonsters ? 'Monsters!' : 'No monsters', !hasMonsters);
        if (hasMonsters) return this.meetMonsters();
        const { hasTrap, trapRoll } = this.chamber;
        await this.rollSmallDie('Trap?', this.sewers.trapDie, trapRoll, hasTrap ? 'A trap!' : 'The chamber is quiet', !hasTrap);
        if (hasTrap) await this.playTrap();
        return false;
    }

    async rollSmallDie(title, sides, natural, verdict, isGood) {
        await this.animator.rollDice({ title, sides, rolls: [natural], natural, verdict, isGood });
        this.rollLog.add(`${title} d${sides}: ${natural}. ${verdict}`);
        await this.animator.wait(350);
    }

    meetMonsters() {
        this.scene.start('SewerFightScene');
        return true;
    }

    async playTrap() {
        const trap = this.sewers.springTrap();
        await this.rollSmallDie('What?', this.sewers.trapTable.traps.length, trap.roll, trap.name, false);
        this.rollLog.add(`${trap.text}.`);
        this.soundBoard.play(trap.preventsSearch ? 'splash' : 'trap');
        for (const hit of trap.hits) await this.playTrapHit(hit);
        if (trap.preventsSearch) this.rollLog.add('There is nothing left to search here.');
    }

    async playTrapHit({ target, check, damage, hpAfter }) {
        const view = this.views.get(target);
        if (check) {
            await this.animator.rollCheck(`${target.name}, Dexterity`, check);
            this.rollLog.add(`${target.name}, Dexterity ${this.animator.narrator.checkRoll(check)}`);
        }
        if (damage > 0) {
            this.rollLog.add(`${this.animator.narrator.damageOf({ target, damage, hpAfter })}.`);
            view.floatText(String(damage), this.styles.red);
            this.animator.showDamage({ target, damage, hpAfter });
        } else {
            this.rollLog.add(`${target.name} is unhurt.`);
            view.floatText('unhurt', this.styles.pale);
        }
        if (target.isSnared) this.rollLog.add(`${target.name} is tangled up and will act last in the next fight.`);
        await this.animator.wait(500);
    }

    offerActions() {
        if (this.sewers.isLost()) return this.showDefeat();
        if (this.conspiracy && !this.conspiracy.isActive()) return this.showYourDeath();
        if (this.sewers.unclaimedAmulets.length > 0) return this.offerAmulet();
        this.phase = 'choosing';
        this.clearTargets();
        this.showInPanel(this.fighterInFocus());
        const choices = [];
        if (this.chamber.canBeSearched) choices.push({ label: 'Search the chamber', onClick: () => this.offerSearching() });
        if (this.sewers.healingOptions().length > 0) choices.push({ label: 'Healing', onClick: () => this.offerHealing() });
        choices.push(...this.sewers.amuletWearers().map(wearer => ({
            label: `Amulet: ${wearer.name} (${wearer.amulet.describe()})`, onClick: () => this.offerPassing(wearer)
        })));
        if (this.canActSecretly()) choices.push({ label: 'Secret act', onClick: () => this.offerSecretActs() });
        choices.push(this.chamber.isHideout
            ? { label: 'Break into the hideout', onClick: () => this.scene.start('HideoutFightScene') }
            : { label: 'Go deeper', onClick: () => this.perform(() => this.goDeeper()) });
        this.actionBar.show('Click a guard to change rows.', choices);
    }

    offerPicking(prompt, targets, act) {
        this.phase = 'picking';
        this.pick = { targets, act };
        this.markTargets(targets, this.friendMarker);
        this.actionBar.show(prompt, [{ label: 'Back', onClick: () => this.offerActions() }]);
    }

    pickGuard(guard) {
        if (this.pick.targets.includes(guard)) this.perform(() => this.pick.act(guard));
    }

    searchers() {
        return this.conspiracy ? [this.conspiracy.traitor] : this.sewers.livingGuards();
    }

    offerSearching() {
        const guards = this.searchers();
        const skills = guards.map(guard => `${guard.name} +${guard.perception()}`).join(', ');
        this.rollLog.add(`Perception: ${skills}`);
        if (this.conspiracy) return this.perform(() => this.playSearch(this.conspiracy.traitor));
        this.offerPicking('Click who searches.', guards, guard => this.playSearch(guard));
    }

    async playSearch(guard) {
        const { check, find } = this.sewers.search(guard);
        await this.animator.rollCheck(`${guard.name} searches`, check);
        if (!find) {
            this.rollLog.add(`${guard.name} finds nothing.`);
            return false;
        }
        await this.rollSmallDie('What is there?', 6, find.roll, find.trace ? 'A trace!' : 'Ugh.', find.trace);
        this.rollLog.add(`${guard.name} finds ${find.text}.`);
        this.soundBoard.play(find.trace ? 'magic' : 'cough');
        await this.animator.wait(500);
        if (find.trace && this.canActSecretly()) await this.offerHiding();
        this.showProgress();
        if (find.trace) this.describeTrail();
        return false;
    }

    canActSecretly() {
        return Boolean(this.conspiracy?.isActive()) && !this.chamber.hasActed && this.conspiracy.colleagues().length > 0;
    }

    ask(prompt, options) {
        this.phase = 'waiting';
        return new Promise(resolve => {
            this.actionBar.show(prompt, options.map(({ key, label }) => ({
                label, onClick: () => {
                    this.actionBar.clear();
                    this.phase = 'playing';
                    resolve(key);
                }
            })));
        });
    }

    async offerHiding() {
        const { hideTrace } = this.conspiracy.difficulties;
        const choice = await this.ask('Nobody has looked closely yet.', [
            { key: 'hide', label: `Hide it (Sleight of Hand ${hideTrace})` },
            { key: 'leave', label: 'Let them see it' }
        ]);
        if (choice === 'leave') return;
        const { check, changes } = this.conspiracy.hideTrace();
        await this.playSecretCheck('Sleight of Hand', check);
        if (check.isSuccess) this.sewers.loseTrace();
        this.rollLog.add(check.isSuccess ? 'The trace is gone. Nobody will miss it.' : 'Someone saw your hand move.');
        await this.showChanges(changes);
    }

    async playSecretCheck(skill, check) {
        this.chamber.hasActed = true;
        await this.animator.rollCheck(`${this.conspiracy.traitor.name}, ${skill}`, check);
    }

    async showChanges(changes) {
        for (const { guard, amount, mood, hasNewMood } of changes) {
            this.views.get(guard).floatText(amount > 0 ? 'suspicious' : 'calmer', amount > 0 ? this.styles.red : this.styles.green);
            if (hasNewMood) this.rollLog.add(`${guard.name} ${mood}.`);
        }
        await this.animator.wait(700);
    }

    offerSecretActs() {
        this.phase = 'waiting';
        const { blame, goAhead } = this.conspiracy.difficulties;
        const choices = [{ label: `Blame somebody (Deception ${blame})`, onClick: () => this.offerBlaming() }];
        if (this.conspiracy.canGoAhead(this.sewers.traces)) {
            choices.push({ label: `Go ahead alone (Stealth ${goAhead})`, onClick: () => this.perform(() => this.goAheadAlone()) });
        }
        choices.push({ label: 'Back', onClick: () => this.offerActions() });
        this.actionBar.show('One secret act in each chamber.', choices);
    }

    offerBlaming() {
        this.offerPicking('Click whom you talk to in private.', this.conspiracy.colleagues(), async listener => {
            const { check, changes } = this.conspiracy.blame(listener);
            await this.playSecretCheck('Deception', check);
            this.rollLog.add(check.isSuccess
                ? `${listener.name} nods, and looks at the others.`
                : `${listener.name} asks why you are telling them this.`);
            await this.showChanges(changes);
            return false;
        });
    }

    async goAheadAlone() {
        const { check, changes } = this.conspiracy.goAhead();
        await this.playSecretCheck('Stealth', check);
        if (!check.isSuccess) {
            this.rollLog.add('"Where are you going?" Everyone is looking at you.');
            await this.showChanges(changes);
            return false;
        }
        return this.meetFugitive();
    }

    async meetFugitive() {
        const { fugitive } = this.conspiracy;
        this.views.forEach((view, guard) => view.container.setVisible(guard === this.conspiracy.traitor));
        const figure = this.showFugitive();
        this.rollLog.add(`${fugitive.name} is alone, and so are you. He still has your button.`);
        const options = [{ key: 'kill', label: 'Kill him' }];
        const willTalk = !fugitive.isBeaten;
        if (willTalk && this.sewers.silver > 0) options.push({ key: 'pay', label: `Pay him all ${this.sewers.silver} silver to leave` });
        if (willTalk) options.push({ key: 'warn', label: 'Warn him about the squad' });
        const choice = await this.ask(willTalk ? `${fugitive.name}: "You again. What now?"` : `${fugitive.name}: "My ribs remember you. No talking."`, options);
        if (choice === 'kill') {
            this.scene.start('DuelScene');
            return true;
        }
        if (choice === 'pay') return this.payFugitive();
        this.conspiracy.isFugitiveWarned = true;
        this.rollLog.add(`${fugitive.name} will be ready, and he will keep quiet about you.`);
        figure.destroy();
        this.views.forEach(view => view.container.setVisible(true));
        return false;
    }

    async payFugitive() {
        const { fugitive } = this.conspiracy;
        this.sewers.silver = 0;
        this.conspiracy.hasPaid = true;
        this.soundBoard.play('coin');
        this.showProgress();
        await this.animator.wait(700);
        return this.endTrip(`${fugitive.name} leaves the town`, 'There is no body to show Heniek.', 'EndingScene', { endingKey: 'leftTown' });
    }

    async playAfterDuel() {
        const { traitor, fugitive } = this.conspiracy;
        const check = this.conspiracy.takeButton();
        await this.animator.rollCheck(`${traitor.name} searches the pockets`, check);
        this.rollLog.add(check.isSuccess ? 'Your button. Nobody will ever see it.' : 'You hear the others coming. The button is still on him.');
        return check.isSuccess
            ? this.endTrip(`${fugitive.name} is dead`, 'No witnesses and no button.', 'EndingScene', { endingKey: 'noWitnesses' })
            : this.endTrip(`${fugitive.name} is dead`, 'Someone else will search the body.', 'AccusationScene', { isKoboldAlive: false });
    }

    showFugitive() {
        const { key, metres } = this.sewers.fugitive;
        const scale = new TextureFactory(this).scaleFor(metres * 0.55);
        return this.add.image(this.fugitiveX, this.fugitiveY, `${key}Armed`).setOrigin(0.54, 0.96).setScale(scale).setFlipX(true);
    }

    endTrip(title, summary, nextScene, details) {
        this.phase = 'finished';
        this.announce(title, this.styles.gold);
        this.actionBar.show(summary, [{ label: 'Continue', onClick: () => this.scene.start(nextScene, details) }]);
        return true;
    }

    describeTrail() {
        const { traces, tracesNeeded, fugitive } = this.sewers;
        if (traces < tracesNeeded) return;
        this.rollLog.add(this.sewers.isHideoutAt(this.chamber.number + 1)
            ? `The trail is fresh. ${fugitive.name} is behind the next wall.`
            : `The trail is clear. It leads deeper, towards ${fugitive.name}.`);
    }

    offerAmulet() {
        const candidates = this.sewers.amuletCandidates();
        const leave = () => {
            this.sewers.unclaimedAmulets.pop();
            this.offerActions();
        };
        if (candidates.length === 0) {
            this.rollLog.add('Everyone already wears an amulet.');
            return leave();
        }
        this.offerPicking('A protection amulet! Click who wears it.', candidates, guard => {
            this.sewers.claimAmulet(guard);
            this.rollLog.add(`${guard.name} puts on the amulet.`);
            this.soundBoard.play('repel');
            this.views.forEach(view => view.showEffects());
            return false;
        });
        this.actionBar.show('A protection amulet! Click who wears it.', [{ label: 'Leave it', onClick: leave }]);
    }

    offerPassing(wearer) {
        const receivers = this.sewers.livingGuards().filter(guard => guard !== wearer);
        this.offerPicking('Click who gets the amulet.', receivers, receiver => {
            this.sewers.swapAmulets(wearer, receiver);
            this.rollLog.add(`${wearer.name} gives the amulet to ${receiver.name}.`);
            this.views.forEach(view => view.showEffects());
            return false;
        });
    }

    offerHealing() {
        this.phase = 'waiting';
        const choices = this.sewers.healingOptions().map(({ guard, ability }) => ({
            label: `${ability.label}: ${guard.name} (${ability.uses})`, onClick: () => this.chooseHealed(guard, ability)
        }));
        this.actionBar.show('Whose supplies?', [...choices, { label: 'Back', onClick: () => this.offerActions() }]);
    }

    chooseHealed(guard, ability) {
        this.offerPicking('Click who is healed.', ability.targets, async target => {
            await this.animator.play(this.sewers.abilityBook.use(ability, guard, target));
            return false;
        });
    }

    async goDeeper() {
        this.shownGuards.filter(guard => guard.isAlive()).forEach(guard => {
            this.tweens.add({ targets: this.views.get(guard).container, x: `+=${this.tunnelDistance}`, duration: 900, ease: 'Sine.easeIn' });
        });
        for (let step = 0; step < 4; step++) {
            this.soundBoard.play('step');
            await this.animator.wait(230);
        }
        this.sewers.enterNextChamber();
        this.scene.restart({ isArriving: true });
        return true;
    }

    async playRest() {
        this.rollLog.add('The squad rests for an hour before the last wall.');
        this.soundBoard.play('heal');
        for (const { guard, healed } of this.sewers.rest()) {
            const view = this.views.get(guard);
            view.showHp(guard.hp);
            view.floatText(healed > 0 ? `+${healed}` : 'rested', this.styles.green);
            if (healed > 0) this.rollLog.add(`${guard.name} recovers ${healed} HP.`);
        }
        await this.animator.wait(900);
    }

    async findHideout() {
        const { fugitive, traces, tracesNeeded, silver } = this.sewers;
        this.rollLog.add(traces >= tracesNeeded ? 'The trail ends here.' : 'The sewers end here.');
        this.rollLog.add(`${fugitive.name} is behind the next wall, and he is not alone.`);
        this.soundBoard.play('laugh');
        await this.animator.wait(900);
        await this.playRest();
        if (this.conspiracy) return false;
        return this.endTrip(`The hideout of ${fugitive.name}`,
            `Guards alive: ${this.sewers.livingGuards().length} of 4. Silver: ${silver}.`, 'SewerScene', { isNewTrip: true });
    }

    showYourDeath() {
        this.phase = 'finished';
        this.soundBoard.play('defeat');
        this.announce('Your guard is dead', this.styles.red);
        this.actionBar.show(`${this.conspiracy.traitor.name} falls in chamber ${this.chamber.number}.`,
            [{ label: 'Continue', onClick: () => this.scene.start('EndingScene', { endingKey: 'yourDeath' }) }]);
    }

    showDefeat() {
        this.phase = 'finished';
        this.soundBoard.play('defeat');
        this.announce('The sewers have taken the whole squad', this.styles.red);
        this.actionBar.show(`Lost in chamber ${this.chamber.number}.`, [{
            label: 'Continue', onClick: () => this.conspiracy
                ? this.scene.start('EndingScene', { endingKey: 'sewersKeep' })
                : this.scene.restart({ isNewTrip: true })
        }]);
    }
}
