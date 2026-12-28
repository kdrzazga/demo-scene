class StoryRuleChecks extends EntranceRuleChecks {
    run() {
        this.checkCoppers();
        this.checkSelling();
        this.checkRefusing();
        this.checkSettling();
        this.checkFallen();
        this.checkShares();
        this.checkEpilogues();
        this.checkRumours();
        return this.results;
    }

    clearMine(expedition) {
        for (const key of expedition.branchKeys) {
            expedition.startBranch(key);
            while (expedition.branch.chambers.length < expedition.branch.length) {
                expedition.branch.enterNextChamber().monsters.forEach(monster => monster.takeDamage(999));
            }
        }
    }

    tell(expedition, ending) {
        return new Epilogue(expedition).compose(ending).lines.join(' ');
    }

    checkCoppers() {
        const expedition = this.expeditionWithReserves(['lump']);
        expedition.emptyPockets({ zawisza: 3, kuba: 6, lump: 4 });
        this.check('the party puts its coppers in the purse', expedition.purse.copper === 9);
        this.heroOf(expedition, 'kuba').hp = 0;
        expedition.fetchReserve(expedition.reserves[0]);
        this.check('a reserve brings his own', expedition.purse.copper === 13);
    }

    checkSelling() {
        const expedition = this.expeditionIn('oldGallery');
        this.heroOf(expedition, 'zawisza').vials.push(new Vial(), new Vial());
        this.heroOf(expedition, 'kuba').vials.push(new Vial());
        expedition.dwarfGold = 21;
        this.check('all vials are counted', expedition.vialCount() === 3);
        expedition.sellVials();
        this.check('selling brings all of Durgin\'s gold', expedition.purse.gold === 21 && expedition.dwarfGold === 0);
        this.check('and takes every vial', expedition.vialCount() === 0);
    }

    checkRefusing() {
        const expedition = this.expeditionIn('oldGallery');
        this.heroOf(expedition, 'kuba').vials.push(new Vial());
        expedition.refuseSale();
        this.check('refusing brings 9 gold and keeps the vials', expedition.purse.gold === 9 && expedition.vialCount() === 1);
        this.check('after that Durgin goes straight to threats',
            expedition.raiseObjection() === 2 && expedition.raiseObjection() === null);
        const pushed = this.expeditionIn('oldGallery');
        [1, 2, 3].forEach(() => pushed.raiseObjection());
        pushed.refuseSale();
        this.check('a party that got past him stays past him', pushed.raiseObjection() === null);
    }

    checkSettling() {
        const expedition = this.expeditionIn('oldGallery');
        this.check('no pay before the mine is clear', !expedition.needsSettling());
        this.clearMine(expedition);
        this.check('a clear mine has to be paid for', expedition.isMineClear() && expedition.needsSettling());
        expedition.receiveWages(expedition.wages);
        this.check('and only once', expedition.purse.gold === 18 && !expedition.needsSettling());
    }

    checkFallen() {
        const expedition = this.expeditionWithReserves(['lump', 'goblin-g']);
        this.check('at first no one has fallen', expedition.fallenCount() === 0);
        this.heroOf(expedition, 'kuba').hp = 0;
        expedition.fetchReserve(expedition.reserves[0]);
        this.heroOf(expedition, 'lump').hp = 0;
        this.check('replaced mercenaries still count as fallen', expedition.fallenCount() === 2);
        this.check('survivors include the reserve', this.keysOf(expedition.survivors()) === 'zawisza,goblin-g');
    }

    checkShares() {
        const expedition = this.expeditionWithReserves(['lump']);
        expedition.purse = { gold: 3, silver: 6, copper: 6 };
        this.check('the purse is shared by all survivors', expedition.shareInCoppers() === 122);
        const epilogue = new Epilogue(expedition);
        this.check('coins are written out', epilogue.formatCoins(122) === '1 gold, 2 silver, 2 copper');
        this.check('empty coins are left out', epilogue.formatCoins(205) === '2 gold, 5 copper' && epilogue.formatCoins(0) === 'nothing at all');
    }

    checkEpilogues() {
        const expedition = this.expeditionWithReserves(['lump']);
        this.check('the good old days end with the rings', this.tell(expedition, 'goodOldDays').endsWith('Red, green and blue.'));
        this.check('the dragon\'s gold restores the castle', this.tell(expedition, 'baronDead').includes('castle on the hill stands again'));
        this.check('no shrine without a necromancer', !this.tell(expedition, 'baronDead').includes('shrine'));
        this.check('Durgin pins up the new notice', this.tell(expedition, 'nextTeam').startsWith('Durgin'));
        expedition.dwarves[0].hp = 0;
        this.check('unless he is dead', this.tell(expedition, 'nextTeam').startsWith('Someone'));
        this.check('waiting reserves are mentioned', this.tell(expedition, 'statues').includes('Lump'));

        const cursed = this.raiseOgre();
        this.check('a necromancer who takes the pay is expelled and drinks',
            this.tell(cursed, 'goodOldDays').includes('expelled') && this.tell(cursed, 'goodOldDays').endsWith('half empty.'));
        this.check('one who beats the dragon is happy to stay', this.tell(cursed, 'baronDead').includes('happy to stay'));
        const pay = new Epilogue(cursed).compose('goodOldDays');
        this.check('the bottle appears when he is expelled', pay.nextPicture === 'bottle' && pay.lines.indexOf(pay.turningLine) === pay.lines.length - 2);
        this.heroOf(cursed, 'palladyn').hp = 0;
        this.check('but not for a dead one', !this.tell(cursed, 'goodOldDays').includes('shrine'));
    }

    checkRumours() {
        const dialogues = new Dialogues();
        const rumours = dialogues.rumours.map(script => dialogues.allLines(script).map(line => line.text).join(' '));
        this.check('the miners know about the rings and the greed',
            rumours.some(text => text.includes('three rings')) && rumours.some(text => text.includes('greed')));
        const scripts = [dialogues.notice, dialogues.deal, dialogues.departure, dialogues.prices, ...dialogues.reserveVisits];
        this.check('every tavern line has a speaker',
            scripts.every(script => dialogues.allLines(script).length === script.length));
    }
}
