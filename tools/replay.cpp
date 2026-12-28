// Independent replay using #254 in its original orientation. Stores the whole
// irregular word. Neither this program nor its outputs are imported by Rocq.
// Build with clang++ or g++ -O3 -std=c++17 replay.cpp -o replay
#include <algorithm>
#include <array>
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

using Clock = unsigned __int128;
using Count = std::int64_t;
constexpr char M254[] = "1RB1RA_1LC1RE_---0LD_1LE1LD_0RA0LF_1LF0LB";
constexpr char M231[] = "1RB1RA_0LC0RF_1LD1LC_1RE1LB_---0RA_1RF0RD";
constexpr char key[] =
    "01010101001101110101010111010011101001011010111101110100111101"
    "010101100101101101001110101010110101010011011111101001110100";
constexpr char added[] = "1010110111010011101001101";
static_assert(sizeof(key) == 123 && sizeof(added) == 26);
constexpr Count visits = 5600000000LL;
constexpr int boot = 10000;
// Use a different width from the 13-cell Rocq proof, so that the block
// boundaries are generally different even when the tape is identical.
constexpr int K = 12;
constexpr int all = (1 << K) - 1;
enum { A, B, C, D, E, F };
std::string decimal(Clock x) {
    std::string s;
    do { s += char('0' + x % 10); x /= 10; } while (x);
    std::reverse(s.begin(), s.end());
    return s;
}
void require(bool valid, const char* message) {
    if (!valid) throw std::runtime_error(message);
}
const char* rule(const char* table, int q, int symbol) {
    return table + 7*q + 3*symbol;
}
void conjugacy() {
    constexpr int renamed[] = {C,D,E,A,B,F};
    for (int q = A; q <= F; ++q) {
        for (int b = 0; b < 2; ++b) {
            auto a = rule(M254,q,b);
            auto t = rule(M231,renamed[q],b);
            require(a[0] == t[0], "different writes");
            if (a[0] == '-') continue;
            require(a[1] != t[1] && renamed[a[2]-'A'] == t[2]-'A', "different rules");
        }
    }
}

// Simulate both actual machines on a blank tape before adopting any skips.
struct Plain {
    static constexpr int radius = 2*boot;
    std::array<unsigned char,2*radius+1> cells{};
    int pos = 0, q = A;
    Count time = 0;
    int at(int i) const {
        require(-radius <= i && i <= radius, "plain tape bounds");
        return cells[radius+i];
    }
    void step(const char* code) {
        auto r = rule(code,q,at(pos));
        require(r[0] != '-', "halt in plain simulation");
        cells[radius+pos] = r[0]-'0';
        pos += r[1]=='R' ? 1 : -1;
        q = r[2]-'A';
        ++time;
    }
};
Plain start() {
    Plain a, b;
    int v = 0;
    while (v < boot) {
        require(a.pos >= -v-2, "passed left frontier");
        if (a.pos == -v-2) {
            require(a.q == E && a.at(a.pos) == 0, "unexpected frontier");
            ++v;
        }
        a.step(M254);
        require(a.time < 200000000, "early step budget exhausted");
    }
    require(a.pos == -boot && a.q == A, "visit boundary");
    while (a.at(a.pos)) a.step(M254);
    require(a.q == A && a.pos + boot == 9416, "wrong initial reserve");
    // Three extra starting transitions in #231, then two extra per climb.
    while (b.time < a.time + 3 + 2*boot) b.step(M231);
    require(b.q == C && b.pos == -1-a.pos, "head mismatch");
    for (int i = -Plain::radius; i < -boot; ++i) require(!a.at(i), "left tail");
    require(a.at(Plain::radius)==0, "plain right endpoint");
    for (int i = boot+1; i <= Plain::radius; ++i) require(!b.at(i), "extra right tail");
    for (int i = -boot; i < Plain::radius; ++i)
        require(a.at(i)==b.at(-1-i), "reflected word mismatch");
    require(b.at(boot)==1 && b.at(boot+1)==0, "extra cell missing");
    return a;
}

// The head enters a block of K cells from either side. Cache its first exit
// by running the exact transition table. Invalid entries stop the replay.
struct Exit {
    std::uint16_t bits, steps;
    std::int8_t next, delta;
};
Exit table[12][all+1];
void build() {
    for (int mode=0; mode<12; ++mode) for (int bits=0; bits<=all; ++bits) {
        int p = mode<6 ? 0 : K-1, q = mode%6, x = bits, t = 0;
        while (0 <= p && p < K) {
            auto r = rule(M254,q,(x>>p)&1);
            if (r[0] == '-' || t >= 65534) { q = -1; break; }
            x = (x & ~(1<<p)) | ((r[0]-'0')<<p);
            p += r[1]=='R' ? 1 : -1;
            q = r[2]-'A';
            ++t;
        }
        if (q>=0 && p<0) q += 6;
        table[mode][bits] = {std::uint16_t(x), std::uint16_t(t),
                             std::int8_t(q), std::int8_t(p<0 ? -1 : 1)};
    }
}

// The tape is blank, then reserve ones, then the explicit word, then blank.
// All block indices count to the right in #254's coordinates. We never
// discard a block except by converting an all-ones block to reserve.
struct Replay {
    int base = 300000000/K;
    std::vector<std::uint16_t> word;
    Count v = boot, reserve = 0, low = 0;
    Clock time = 0;
    explicit Replay(const Plain& p) : word(base+5000,0) {
        time = p.time;
        reserve = low = p.pos + boot;
        for (int i=p.pos; i<=Plain::radius; ++i)
            word[base+(i-p.pos)/K] |= p.at(i)<<((i-p.pos)%K);
    }
    void next() {
        int h = base, mode = A;
        for (;;) {
            while (h>=base) {
                require(h<int(word.size()), "increase right storage");
                auto r = table[mode][word[h]];
                require(r.next>=0, "failed tile");
                word[h] = r.bits;
                time += r.steps;
                h += r.delta;
                mode = r.next;
            }
            if (mode == D+6) break;
            require(reserve>=K && base>0, "reserve or left storage exhausted");
            reserve -= K;
            low = std::min(low,reserve);
            word[--base] = all;
        }
        // D1 across the old ones, D0 E0, then A1 across the new ones.
        time += 2*reserve+3;
        ++v;
        ++reserve;
        while (base<int(word.size()) && word[base]==all) {
            ++base;
            time += K;
            reserve += K;
        }
        require(base<int(word.size()), "no explicit word");
    }
    Count n() const { return reserve + __builtin_ctz(~unsigned(word[base])); }
    Clock foot() const { return time + (n()-reserve); }
    std::string prefix(int length) const {
        std::string s;
        const int offset = int(n()-reserve);
        for (int j=offset; j<offset+length; ++j)
            s += char('0' + ((word.at(base+j/K)>>(j%K))&1));
        return s;
    }
    void report() const {
        std::cout << "Visit " << v << "  #254 ones " << n()
                  << "  steps at word " << decimal(foot())
                  << "  #231 ones " << n()+1
                  << "  steps at word " << decimal(foot()+2*v+3) << std::endl;
    }
};

int main(int argc, char** argv) try {
    const bool short_run = argc==2 && std::string(argv[1])=="--short";
    const bool compare = argc==2 && std::string(argv[1])=="--checkpoints";
    require(short_run || compare || argc==1,"usage: replay [--short|--checkpoints]");
    conjugacy();
    Replay s(start());
    build();
    s.report();
    require(decimal(s.foot()-s.n()+1)=="98658029", "wrong boot clock");
    while (s.v < 30000000) s.next();
    s.report();
    require(s.n()==28822305 && decimal(s.foot()-s.n()+1)=="864573434721961",
            "30M published checkpoint");
    if (short_run) { std::cout << "Short regression only.\n"; return 0; }
    auto advance_to = [&s](Count target) {
        while (s.v < target) s.next();
        require(s.v==target, "out-of-order visits");
    };
    auto three_billion = [&]() {
        advance_to(3000000000LL);
        s.report();
        require(s.n()==2881805589LL && decimal(s.foot()-s.n()+1)=="8645095534069998883",
                "3B published checkpoint");
    };
    if (compare) {
        for (int i=1;i<=32;++i) {
            Count visit;
            std::string expected;
            require(bool(std::cin >> visit >> expected), "missing checkpoint");
            require(visit==175000000LL*i && expected.size()<=4160 &&
                    expected.size()>=122 && expected.front()=='0', "invalid checkpoint");
            if (s.v<3000000000LL && visit>3000000000LL) three_billion();
            advance_to(visit);
            require(s.prefix(int(expected.size()))==expected, "checkpoint disagrees");
            std::cout << "Matched section " << i << " at visit " << s.v
                      << " (" << expected.size() << " normalized bits)" << std::endl;
        }
        std::string trailing;
        require(!(std::cin >> trailing), "unexpected extra checkpoint");
    } else {
        three_billion();
        advance_to(visits);
    }
    s.report();
    require(s.n()==5374742393LL && s.prefix(122)==key, "did not reach return");
    const auto n=s.n();
    const auto time=s.foot();
    const auto w=s.prefix(192);
    std::cout << "KEY = " << s.prefix(122) << std::endl;
    for (int j=0;j<50;++j) s.next();
    s.report();
    require(s.n()==n+25 && s.prefix(217)==std::string(key)+added+w.substr(122),
            "different word after 50 visits");
    require(s.foot()-time==Clock(18933+100*(n-1)), "different return cost");
    std::cout << "PASS. Reached KEY from blank and checked the 50-visit return.\n";
    std::cout << "Minimum implicit reserve during block replay = " << s.low << "\n";
    return 0;
} catch (const std::exception& e) {
    std::cerr << "REJECTED. " << e.what() << '\n';
    return 1;
}
