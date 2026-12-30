class VerdictRuleChecks extends ConspiracyRuleChecks {
    run() {
        this.checkSurrender();
        this.checkReplies();
        this.checkVotes();
        this.checkConfession();
        this.checkSquadFight();
        this.checkEndings();
        return this.results;
    }

    accuse(caseDetails = { hasRunOut: true, hasChased: true }, isKoboldAlive = true) {
        const plot = this.conspire(caseDetails);
        const caseFile = Object.assign(new CaseFile(), caseDetails);
        return { ...plot, verdict: new Verdict(plot.conspiracy, caseFile, isKoboldAlive) };
    }

    checkSurrender() {
        const { dice, conspiracy } = this.conspire();
        const bestiary = new Bestiary();
        const kobold = bestiary.createFugitive(conspiracy.fugitive);
        const gang = bestiary.createGroup('kobold', 1);
        kobold.surrenderBelow = 9;
        kobold.hidesBehindOthers = true;
        const battle = new Battle(conspiracy.guards, [...gang, kobold], dice);
        const [olaf] = conspiracy.guards;
        dice.load([15, 3, 1]);
        this.check('the kobold hides behind his gang', battle.strike(olaf, olaf.weapons[0], kobold).rolls.length === 2);
        battle.wound(gang[0], 99);
        dice.load([15, 1]);
        this.check('without it he does not', battle.strike(olaf, olaf.weapons[0], kobold).rolls.length === 1);
        this.check('at 12 HP he still fights', kobold.hp === 12 && battle.outcome === null);
        battle.wound(kobold, 50);
        this.check('below half HP he always lives to talk', kobold.hp === 1 && battle.outcome === 'accusation');
    }

    checkReplies() {
        const { verdict, conspiracy, guard } = this.accuse();
        this.check('the difficulty is 6 + Insight + suspicion', verdict.difficultyFor(guard('olaf'), 'liar') === 11);
        this.check('one missing button makes a bad excuse', verdict.difficultyFor(guard('olaf'), 'anyone') === 12);
        conspiracy.robbedGuard = guard('olaf');
        this.check('two make a good one', verdict.difficultyFor(guard('olaf'), 'anyone') === 9);
        this.check('Zuza helps if the squad ran after the kobold', verdict.difficultyFor(guard('olaf'), 'zuza') === 10);
        const lazy = this.accuse({ hasRunOut: false, hasChased: false });
        this.check('and hurts if it stayed inside', lazy.verdict.difficultyFor(lazy.guard('olaf'), 'zuza') === 14);
        this.check('striking him down looks bad', verdict.difficultyFor(guard('olaf'), 'strike') === 14);
        const { verdict: overBody } = this.accuse(undefined, false);
        this.check('a dead kobold cannot be a liar', overBody.availableReplies().map(reply => reply.key).join() === 'anyone,zuza,confess');
    }

    checkVotes() {
        const { dice, conspiracy, verdict } = this.accuse();
        dice.load([8, 7, 20]);
        verdict.vote('liar');
        this.check('Olaf believes 11 and Elandor does not believe 10',
            this.namesOf(verdict.believers) === 'Olaf,Strażnik Teksasu' && this.namesOf(verdict.doubters) === 'Elandor');
        this.check('a majority of believers closes the case', verdict.ending() === 'caseClosed');
        dice.load([1, 1, 20]);
        verdict.vote('liar');
        this.check('a majority of doubters means a trial', verdict.ending() === 'shortTrial');
        conspiracy.colleagues()[2].takeDamage(99);
        dice.load([20, 1]);
        const votes = verdict.vote('liar');
        this.check('the dead do not vote', votes.length === 2);
        this.check('a tie means a fight', verdict.ending() === 'guardAgainstGuard');
    }

    checkConfession() {
        const { conspiracy, verdict } = this.accuse();
        this.check('friends save the life of a traitor who confesses', verdict.isBanished());
        conspiracy.changeAll(2);
        this.check('without them he is executed', !verdict.isBanished());
    }

    checkSquadFight() {
        const { guard } = this.conspire();
        const elandor = guard('elandor');
        elandor.hp = 7;
        const opponent = new Bestiary().createOpponent(elandor);
        this.check('a colleague fights with his own HP and weapon', opponent.hp === 7 && opponent.armorClass === 16 && opponent.weapons[0].attacks === 2);
    }

    checkEndings() {
        const { conspiracy, verdict } = this.accuse();
        const epilogue = new Epilogue(conspiracy, verdict);
        const { summary } = epilogue.tell('yourDeath');
        this.check('after your death the message names the executed kobold', summary.includes('You died') && summary.includes('Maciek'));
        this.check('a guilty guard is executed', epilogue.tell('shortTrial').isTraitorExecuted);
        this.check('a banished one is not', !epilogue.tell('confession').isTraitorExecuted);
        conspiracy.changeAll(2);
        this.check('without friends a confession leads to the scaffold', epilogue.tell('confession').isTraitorExecuted);
        const stories = Object.keys(epilogue.tellers).map(key => epilogue.tell(key));
        this.check('every ending has a title, a place and lines', stories.every(({ title, place, lines, summary }) => title && place && summary && lines.length > 0));
    }
}
