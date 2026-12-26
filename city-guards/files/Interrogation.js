class Interrogation {
    constructor(caseFile, guards, dice) {
        this.caseFile = caseFile;
        this.guards = guards;
        this.dice = dice;
        this.movesLeft = 6;
        this.minutesPerMove = 5;
        this.difficulty = 12;
        this.hasComparedScars = false;
        this.testimonies = {
            andrzej: {
                details: [
                    { text: 'I was at the grate on Wednesday, yes. Every day. I live off what people pour out there.', note: 'Was at the grate' },
                    { text: 'The knife is mine. The blood is from a fish. What do you clean your fish with?', note: 'Has a knife with blood on it' },
                    { text: 'I know the girl. She never looks at me. She never looks at anybody.', note: 'Knows Zuza' }
                ],
                panic: { text: 'I was in church! No, in the tavern! In both!', note: 'Church or tavern?' },
                confession: { text: 'Yes! It was me! I also stole the moon, if you like!', note: 'Confessed, after a beating' },
                thanks: 'Bread? With butter? Ask, guard. Ask.'
            },
            maciek: {
                details: [
                    { text: 'I slept in the sewer. Alone. Who should swear for me, the rats?', note: 'Nobody saw him that evening' },
                    { text: 'The blacksmith threw me out of his smithy last month. I was only getting warm.', note: 'Quarrelled with Zuza\'s father' },
                    { text: 'I heard a scream and ran. A kobold always runs when somebody screams.', note: 'Ran away from the scream' }
                ],
                panic: { text: 'It was Andrzej! Or a troll! A small troll!', note: 'Blames Andrzej, or a troll' },
                confession: { text: 'I did it! I did it! What did I do?', note: 'Confessed, after a beating' },
                thanks: 'Nobody has ever given me soup. What do you want to know?'
            }
        };
        this.toldCount = { andrzej: 0, maciek: 0 };
        this.notes = { andrzej: [], maciek: [] };
    }

    minutesLeft() {
        return this.movesLeft * this.minutesPerMove;
    }

    isOver() {
        return this.movesLeft === 0;
    }

    bestAt(skill) {
        return this.guards.reduce((best, guard) => guard.skills[skill] > best.skills[skill] ? guard : best);
    }

    hasMoreToTell(suspect) {
        return this.toldCount[suspect.key] < this.testimonies[suspect.key].details.length;
    }

    ask(suspect) {
        return this.question(suspect, 'insight', null);
    }

    threaten(suspect) {
        return this.question(suspect, 'intimidation', this.testimonies[suspect.key].panic);
    }

    question(suspect, skill, answerOnFailure) {
        this.movesLeft--;
        const guard = this.bestAt(skill);
        const check = this.dice.check(guard.skills[skill], this.difficulty, this.caseFile.isFriendly(suspect));
        const answer = check.isSuccess ? this.nextDetail(suspect) : answerOnFailure;
        if (answer) this.writeDown(suspect, answer.note);
        return { guard, check, answer };
    }

    nextDetail(suspect) {
        const detail = this.testimonies[suspect.key].details[this.toldCount[suspect.key]];
        this.toldCount[suspect.key]++;
        return detail;
    }

    useForce(suspect) {
        this.movesLeft--;
        suspect.isBeaten = true;
        const { confession } = this.testimonies[suspect.key];
        this.writeDown(suspect, confession.note);
        return confession;
    }

    offerFood(suspect) {
        this.movesLeft--;
        suspect.isFed = true;
        return this.testimonies[suspect.key].thanks;
    }

    compareScars() {
        this.movesLeft--;
        this.hasComparedScars = true;
        this.writeDown(this.caseFile.suspect('andrzej'), 'A big scar on the left cheek');
        this.writeDown(this.caseFile.suspect('maciek'), 'A scar on the left cheek, a little smaller');
    }

    writeDown(suspect, note) {
        const notes = this.notes[suspect.key];
        if (!notes.includes(note)) notes.push(note);
    }
}
