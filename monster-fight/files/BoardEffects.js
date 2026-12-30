class BoardEffects {
    constructor(scene, view, sounds) {
        this.scene = scene;
        this.view = view;
        this.sounds = sounds;
        this.impactDelay = 450;
        this.endingDelay = 1000;
    }

    readState(duel) {
        const tracks = Object.values(duel.tracks);
        return {
            monsters: duel.players.map(({ monster }) => ({ hp: monster.hp, energy: monster.energy, isShielded: Boolean(monster.findShield()) })),
            positions: Object.fromEntries(tracks.map(track => [track.colour, track.position])),
            trapCount: tracks.reduce((total, track) => total + track.traps.length, 0)
        };
    }

    play(monsterViews, activeIndex, before, after, canBlock) {
        const sprungTraps = Math.max(0, before.trapCount - after.trapCount);
        if (sprungTraps > 0) {
            this.sounds.play('trap');
        }
        for (const colour of Object.keys(after.positions)) {
            if (after.positions[colour] !== before.positions[colour]) {
                this.view.slideIndicator(colour, before.positions[colour]);
                this.sounds.play('move');
            }
        }
        monsterViews.forEach((monsterView, index) => {
            const old = before.monsters[index];
            const now = after.monsters[index];
            const isOpponent = index !== activeIndex;
            const isBlocked = isOpponent && canBlock && old.isShielded && !now.isShielded;
            const lostHp = old.hp - now.hp;
            if (isBlocked || isOpponent && lostHp > sprungTraps) {
                this.playAttack(monsterViews[activeIndex], monsterView, isBlocked, lostHp);
            } else if (lostHp > 0) {
                this.showWound(monsterView, lostHp);
            } else if (lostHp < 0) {
                monsterView.showChange(`+${-lostHp} ❤️`, '#8fe07a');
                this.sounds.play('heal');
            }
            if (now.energy > old.energy) {
                monsterView.showChange(`+${now.energy - old.energy} ⚡`, '#ffd95e', 1);
                this.sounds.play('energy');
            }
        });
    }

    playAttack(attacker, target, isBlocked, lostHp) {
        attacker.attack(target);
        this.sounds.play(attacker.monsterName);
        this.scene.time.delayedCall(this.impactDelay, () => {
            if (isBlocked) {
                target.showChange('BLOCKED', '#9fd0ff');
                this.sounds.play('blocked');
            }
            if (lostHp > 0) {
                this.showWound(target, lostHp);
            }
        });
    }

    showWound(monsterView, lostHp) {
        monsterView.shake();
        monsterView.showChange(`-${lostHp} ❤️`, '#ff6a55');
        this.sounds.play('hit');
    }

    playEnding(winnerView, loserView, hasHumanWon) {
        this.scene.time.delayedCall(this.endingDelay, () => {
            winnerView.celebrate();
            loserView.fall();
            this.sounds.play(hasHumanWon ? 'victory' : 'defeat');
        });
    }

    tossDice(indexes) {
        this.view.tumbleDice(indexes);
        this.sounds.play('dice');
    }
}
