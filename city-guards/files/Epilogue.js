class Epilogue {
    constructor(conspiracy, verdict) {
        this.conspiracy = conspiracy;
        this.verdict = verdict;
        this.heniek = 'Commandant Heniek';
        this.judge = 'Judge';
        this.tellers = {
            caseClosed: () => this.tellCaseClosed(),
            shortTrial: () => this.tellShortTrial(),
            guardAgainstGuard: () => this.tellGuardAgainstGuard(),
            confession: () => this.tellConfession(),
            noWitnesses: () => this.tellNoWitnesses(),
            leftTown: () => this.tellLeftTown(),
            sewersKeep: () => this.tellSewersKeep(),
            yourDeath: () => this.tellYourDeath()
        };
    }

    tell(key) {
        return this.tellers[key]();
    }

    survivors() {
        return this.conspiracy.guards.filter(guard => guard.isAlive());
    }

    firstColleague() {
        return this.conspiracy.colleagues()[0];
    }

    tellCaseClosed() {
        const { traitor, fugitive } = this.conspiracy;
        const lines = [
            [this.heniek, `${fugitive.name} is dead, and Haselbach has justice. Good work, for once.`],
            [this.heniek, `And ${traitor.name}. Sew that button on.`],
            [traitor.name, 'At once, commandant.'],
            ['', 'The needle does not shake at all.']
        ];
        const isSilent = this.conspiracy.isFugitiveWarned || this.conspiracy.hasPersuadedFugitive;
        return { title: 'Case closed', place: 'guardhouse', opening: 'The guardhouse, in the evening.', lines,
            summary: isSilent ? 'The kobold never said a name.' : 'The guards believed a colleague.\nThe kobold told the truth.' };
    }

    tellShortTrial() {
        const { traitor } = this.conspiracy;
        return {
            title: 'A short trial', place: 'court', opening: 'Within the hour a judge comes.',
            lines: [
                [this.judge, 'A button, a dead merchant and a kobold\'s word. That is more than we had last time.'],
                [traitor.name, 'Last time you were wrong.'],
                [this.judge, 'Last time nobody complained. Next case.']
            ],
            isTraitorTaken: true,
            isTraitorExecuted: true,
            scaffoldLines: [
                [this.judge, 'Justice has been done. We still have the rope from last time.'],
                [this.firstColleague().name, `I shared a guardroom with ${traitor.name} for years.`],
                [this.heniek, 'So did I. Back to work. All of you.']
            ],
            summary: `The same judge, the same hour, the same scaffold.\n${traitor.name} is executed.`
        };
    }

    tellGuardAgainstGuard() {
        const { traitor } = this.conspiracy;
        const names = this.survivors().map(guard => guard.name).join(' and ');
        const isTraitorSafe = traitor.isAlive();
        const reporter = isTraitorSafe ? traitor : this.verdict.doubters.find(guard => guard.isAlive());
        return {
            title: 'Guard against guard', place: 'guardhouse', opening: 'The guardhouse. Somebody has to write the report.',
            lines: [
                [this.heniek, 'Killed by monsters? All of them?'],
                [reporter.name, isTraitorSafe ? 'It was dark, commandant.' : `${traitor.name} hired the kobold. The rest is in the report.`],
                [this.heniek, 'Those are sword wounds.'],
                ['', 'Heniek signs it. He has too few guards left to ask twice.']
            ],
            summary: isTraitorSafe
                ? `${names} came back, and wrote the report.`
                : `Your guard is dead.\nThe other side wrote the report.`
        };
    }

    tellConfession() {
        const { traitor } = this.conspiracy;
        const friends = this.verdict.friends();
        const isBanished = this.verdict.isBanished();
        return {
            title: 'Confession', place: 'court', opening: 'A judge comes within the hour.\nThis time nobody has to be recognized.',
            lines: [
                [traitor.name, 'Haselbach took everything my family had. I took one thing back.'],
                ...friends.map(guard => [guard.name, 'He is one of us. He told the truth when he did not have to.']),
                [this.judge, isBanished ? 'Leave the town before sunrise. Leave the uniform here.' : 'Too few voices. The law is short, and so is the rope.']
            ],
            isTraitorTaken: true,
            isTraitorExecuted: !isBanished,
            scaffoldLines: [
                [this.judge, 'He confessed. That saved us half an hour.'],
                [this.firstColleague().name, 'He told the truth, and this is what it cost him.']
            ],
            summary: isBanished ? `${traitor.name} is banished.\nThe uniform stays, with one button missing.` : `${traitor.name} is executed, and has nothing left to hide.`
        };
    }

    tellNoWitnesses() {
        const { traitor, fugitive } = this.conspiracy;
        return {
            title: 'No witnesses', place: 'guardhouse', opening: 'The guardhouse, the next morning.',
            lines: [
                [this.heniek, this.firstColleague()
                    ? `So ${fugitive.name} was already dead when they found him. Lucky.`
                    : `So they all died, and only you came back. And ${fugitive.name} is dead too. Lucky.`],
                [this.heniek, 'One more question.'],
                [traitor.name, 'Yes, commandant?'],
                [this.heniek, 'I see you have found your button.']
            ],
            summary: 'Nobody knows.\nNobody will ever ask again. Probably.'
        };
    }

    tellLeftTown() {
        const { traitor, fugitive } = this.conspiracy;
        return {
            title: 'He left the town', place: 'street', opening: 'That night, on the road out of the town.', isKoboldLeaving: true,
            lines: [
                [fugitive.name, 'A pleasure to work for you, guard.'],
                ['', 'There is no body and no culprit. Heniek shouts for a week, and then he stops.'],
                [traitor.name, 'It is over.']
            ],
            summary: 'A year later another merchant is found dead,\nthree towns away. In his hand there is a purse from N.'
        };
    }

    tellSewersKeep() {
        return {
            title: 'The sewers keep them', place: 'street', opening: 'The town waits for a day, and then for another.', hasRats: true,
            lines: [
                [this.heniek, 'Five guards. I have five guards left.'],
                ['', 'Something scratches under the grate.']
            ],
            summary: 'Nobody came back.\nThe town has five guards, and a great many rats.'
        };
    }

    tellYourDeath() {
        const { traitor, fugitive } = this.conspiracy;
        return {
            title: 'You died', place: 'scaffold', opening: 'A few days later.',
            lines: [
                [this.heniek, `${fugitive.name}. This time we have the right one.`],
                [this.firstColleague().name, `That was for ${traitor.name}.`],
                [this.heniek, `${traitor.name} died in service. The town will pay for the funeral.`]
            ],
            summary: `You died.\nYour colleagues found and executed the kobold ${fugitive.name}.`
        };
    }
}
