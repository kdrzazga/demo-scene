class Verdict {
    constructor(conspiracy, caseFile, isKoboldAlive) {
        this.conspiracy = conspiracy;
        this.caseFile = caseFile;
        this.isKoboldAlive = isKoboldAlive;
        this.baseDifficulty = 6;
        this.friendlyUpTo = 3;
        this.voicesNeeded = 2;
        this.believers = [];
        this.doubters = [];
        this.replies = [
            { key: 'liar', label: 'He lies to save his skin', needsKobold: true, modifier: () => 0 },
            { key: 'anyone', label: 'Anyone could have lost it', modifier: () => conspiracy.robbedGuard ? -2 : 1 },
            { key: 'zuza', label: 'Trust a kobold, after Zuza?', modifier: () => this.zuzaModifier() },
            { key: 'strike', label: 'Strike the kobold down', needsKobold: true, modifier: () => 3 },
            { key: 'confess', label: 'Confess' }
        ];
    }

    zuzaModifier() {
        if (this.caseFile.hasChased) return -1;
        return this.caseFile.hasRunOut ? 0 : 2;
    }

    availableReplies() {
        return this.replies.filter(reply => this.isKoboldAlive || !reply.needsKobold);
    }

    difficultyFor(guard, replyKey) {
        const reply = this.replies.find(candidate => candidate.key === replyKey);
        return this.baseDifficulty + guard.skills.insight + this.conspiracy.suspicion.levelOf(guard) + reply.modifier();
    }

    vote(replyKey) {
        const { traitor, dice } = this.conspiracy;
        const votes = this.conspiracy.colleagues().map(guard => ({ guard, check: dice.check(traitor.skills.deception, this.difficultyFor(guard, replyKey)) }));
        this.believers = votes.filter(vote => vote.check.isSuccess).map(vote => vote.guard);
        this.doubters = votes.filter(vote => !vote.check.isSuccess).map(vote => vote.guard);
        return votes;
    }

    ending() {
        if (this.believers.length === this.doubters.length) return 'guardAgainstGuard';
        return this.believers.length > this.doubters.length ? 'caseClosed' : 'shortTrial';
    }

    friends() {
        return this.conspiracy.colleagues().filter(guard => this.conspiracy.suspicion.levelOf(guard) <= this.friendlyUpTo);
    }

    isBanished() {
        return this.friends().length >= this.voicesNeeded;
    }
}
