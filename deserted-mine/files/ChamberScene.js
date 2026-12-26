class ChamberScene extends CampScene {
    constructor() {
        super('ChamberScene');
        this.tunnelX = 1090;
        this.tunnelY = 330;
    }

    create(data) {
        this.expedition = this.currentExpedition();
        this.branch = this.expedition.branch;
        this.chamber = this.branch.chamber;
        this.pick = null;
        this.createStage([], null);
        this.showTitle();
        if (!this.chamber.isLast) this.backdrop.addTunnel(this.tunnelX, this.tunnelY);
        if (this.isOgreLyingHere()) this.backdrop.addFallenOgre(880, 440);
        this.showInPanel(this.fighterInFocus());
        if (data.isArriving) this.perform(() => this.arrive(data.isNew));
        else this.offerActions();
    }

    isOgreLyingHere() {
        return this.chamber.isOgreLair && !this.chamber.hasMonsters() && !this.chamber.isOgreRisen;
    }

    showTitle() {
        const styles = new TextStyles();
        this.add.text(640, 26, `${this.branch.name}: chamber ${this.chamber.number}`, styles.make(22, styles.gold)).setOrigin(0.5);
    }

    async arrive(isNew) {
        const chamber = this.chamber;
        this.rollLog.add(`${this.branch.name}, chamber ${chamber.number}.`);
        if (!isNew) return this.revisit();
        if (chamber.isLast || chamber.isOgreLair) {
            this.rollLog.add(chamber.isLast ? 'A dead end. Something moves in the dark.' : 'Something huge breathes in the dark.');
            await this.animator.wait(900);
            return this.meetMonsters();
        }
        const isAmbushed = chamber.monsterRoll === 1;
        const quietVerdict = chamber.hasMonsters() ? 'Only rats' : 'No monsters';
        await this.rollSmallDie('Monsters?', 3, chamber.monsterRoll, isAmbushed ? 'Monsters!' : quietVerdict, !isAmbushed);
        if (isAmbushed) return this.meetMonsters();
        await this.rollSmallDie('Trap?', 10, chamber.trapRoll, chamber.hasTrap ? 'A trap!' : 'The chamber is quiet', !chamber.hasTrap);
        if (chamber.hasTrap) await this.playTrap();
        if (!chamber.hasMonsters() || this.expedition.isLost()) return false;
        this.rollLog.add('The rats of the Deep shaft have smelled you.');
        await this.animator.wait(900);
        return this.meetMonsters();
    }

    async revisit() {
        if (!this.chamber.hasMonsters()) return false;
        this.rollLog.add('The monsters are still here.');
        await this.animator.wait(900);
        return this.meetMonsters();
    }

    meetMonsters() {
        this.scene.start('BattleScene');
        return true;
    }

    async playTrap() {
        const trap = this.expedition.springTrap();
        const victim = trap.trapRoll === null ? 'everyone' : trap.hits[0].target.name;
        await this.rollSmallDie('Who?', 12, trap.victimRoll, victim, false);
        if (trap.trapRoll !== null) await this.rollSmallDie('What?', 6, trap.trapRoll, trap.name, false);
        this.rollLog.add(`${trap.text}.`);
        this.soundBoard.play('trap');
        for (const hit of trap.hits) await this.playTrapHit(hit);
        await this.playCollapses(trap.collapsed);
    }

    async playCollapses(servants) {
        for (const servant of servants) await this.animator.play({ type: 'collapse', target: servant, hpAfter: 0 });
    }

    async playTrapHit(hit) {
        const styles = new TextStyles();
        const view = this.views.get(hit.target);
        if (hit.check) await this.rollCheck(`${hit.target.name}, balance`, hit.check);
        if (hit.isBlocked) {
            this.rollLog.add(`${hit.target.name}'s armour takes it.`);
            view.floatText('armour', styles.pale);
        } else if (hit.damage === 0) {
            this.rollLog.add(`${hit.target.name} is unhurt.`);
            view.floatText('unhurt', styles.pale);
        } else {
            this.rollLog.add(this.animator.narrator.damageOf(hit));
            view.floatText(this.animator.damageLabel(hit), styles.red);
            this.animator.showDamage(hit);
        }
        await this.animator.wait(500);
    }

    offerActions() {
        if (this.expedition.isLost()) return this.showDefeat();
        this.openChoosing();
        const choices = [];
        if (!this.chamber.isSearched) choices.push({ label: 'Search the chamber', onClick: () => this.offerSearching() });
        if (this.expedition.lightBearer()) {
            choices.push({ label: 'Produce Flame', onClick: () => this.perform(() => this.playLighting()) });
        }
        choices.push(...this.supplyChoices(), ...this.ogreLairChoices());
        if (!this.chamber.isLast) {
            choices.push({ label: 'Go deeper', onClick: () => this.perform(() => this.playLeaving(() => this.goDeeper())) });
        }
        choices.push({
            label: 'Back to the entrance',
            onClick: () => this.perform(() => this.playLeaving(() => this.returnToEntrance()))
        });
        this.actionBar.show('Click a mercenary to change rows.', choices);
    }

    ogreLairChoices() {
        if (!this.chamber.isOgreLair) return [];
        if (!this.chamber.isBodySearched) {
            return [{ label: 'Look at the old clothes', onClick: () => this.perform(() => this.playBodySearch()) }];
        }
        if (!this.expedition.scrollReader()) return [];
        return [{ label: 'The black scroll', onClick: () => this.offerScroll() }];
    }

    async playBodySearch() {
        this.expedition.searchBody();
        for (const line of [
            'A skeleton in rags that were once a black cloak. It has lain here for a very long time.',
            'Among the rags: a scroll of black, crumbling paper.',
            this.expedition.scrollReader()
                ? '(P)Alladyn knows the letters, but not the words.'
                : 'No one here can read a single letter of it.'
        ]) {
            this.rollLog.add(line);
            await this.animator.wait(1100);
        }
        return false;
    }

    offerScroll() {
        this.phase = 'waiting';
        this.actionBar.show('Should (P)Alladyn read it aloud?', [
            { label: 'Read it aloud', onClick: () => this.perform(() => this.playScroll()) },
            { label: 'Leave it unread', onClick: () => this.offerActions() }
        ]);
    }

    async playScroll() {
        const burn = this.expedition.readScroll();
        const view = this.views.get(burn.target);
        this.rollLog.add(`The scroll bursts into flames. ${this.animator.narrator.damageOf(burn)}.`);
        view.floatText(this.animator.damageLabel(burn), new TextStyles().red);
        this.animator.showDamage(burn);
        this.soundBoard.play('curse');
        this.cameras.main.flash(700, 110, 40, 160);
        await this.animator.wait(1200);
        if (!burn.hasRaisedOgre) return false;
        this.rollLog.add('Everyone feels a wave of evil. That was a necromancer\'s spell.');
        await this.animator.wait(1200);
        this.rollLog.add('The dead ogre stands up and waits for his master\'s orders.');
        this.soundBoard.play('roar');
        this.cameras.main.shake(500, 0.006);
        await this.animator.wait(900);
        this.scene.restart({});
        return true;
    }

    offerSearching() {
        this.offerPicking('Click who searches.', this.expedition.livingPeople(), hero => this.playSearching(hero));
    }

    async playSearching(searcher) {
        const { check, lootRoll, mining, find } = this.expedition.search(searcher);
        if (check) await this.rollCheck(`${searcher.name} searches`, check);
        if (lootRoll !== null) await this.rollSmallDie('What is there?', 6, lootRoll, mining ? 'Something red...' : find.text, lootRoll > 2);
        if (mining) await this.rollCheck(`${mining.miner.name}, mining`, mining.check);
        this.rollLog.add(`${searcher.name} finds ${find.text}.`);
        if (find.coin || find.vials) this.soundBoard.play('coin');
        this.refreshPurse();
        if (find.vials) this.offerVialsTo(find.vials);
        return false;
    }

    offerVialsTo(vials) {
        this.offerPicking('Dragon\'s blood! Click who carries it.', this.expedition.livingMercenaries(), hero => {
            hero.vials.push(...vials);
            this.rollLog.add(`${hero.name} takes the dragon's blood. It stays corked until you open it.`);
        }, false);
    }

    async playLighting() {
        const { bearer, check } = this.expedition.tryToLight();
        await this.rollCheck(`${bearer.name}, Produce Flame`, check);
        if (!check.isSuccess) return false;
        this.rollLog.add('Light fills the chamber. Searching has advantage.');
        this.soundBoard.play('fire');
        this.showLight();
        return false;
    }

    async playLeaving(move) {
        const attempts = this.expedition.lookForGoldOnce();
        if (attempts.length > 0) await this.playGold(attempts);
        move();
        return true;
    }

    async playGold(attempts) {
        const styles = new TextStyles();
        for (const { hero, natural, hasFound } of attempts) {
            this.views.get(hero).floatText(hasFound ? 'gold!' : String(natural), hasFound ? styles.gold : styles.dim);
        }
        const finders = attempts.filter(attempt => attempt.hasFound).map(attempt => attempt.hero.name);
        this.rollLog.add(finders.length > 0 ? `A piece of gold for: ${finders.join(', ')}.` : 'No one spots any gold on the way.');
        if (finders.length > 0) this.soundBoard.play('coin');
        this.refreshPurse();
        await this.animator.wait(1100);
    }

    goDeeper() {
        const isNew = this.branch.goDeeper();
        this.scene.restart({ isArriving: true, isNew });
    }

    returnToEntrance() {
        if (this.branch.isClear()) this.rollLog.add(`The ${this.branch.name} is clear.`);
        super.returnToEntrance();
    }
}
