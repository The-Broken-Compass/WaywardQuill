local _,ST=...
local tables={
["NPC"]={{"Anya","Bram","Cerys","Dain","Edda","Finn","Galen","Iona","Jory","Kestrel","Lark","Mira","Neris","Orin","Perrin","Rhea","Sable","Tamsin"},{"Ash","Brook","Copper","Fen","Hearth","Moss","Reed","Rook","Thistle","Wren","Yew"},{"a weary courier","a boastful cook","a retired guard","a traveling scribe","an absentminded cartographer","a cheerful gravedigger","a shy blacksmith","a storyteller who forgets endings"},{"seeks a missing keepsake","owes a favor","collects odd buttons","is hiding a harmless secret","wants to apologize","has sworn off adventure"}},
["Weather"]={{"Cold rain","A low mist","A sudden warm gust","Thunder without rain","A silver frost","A dust storm","Gentle snowfall","A clear starry sky"},{"reveals fresh tracks","muffles distant voices","makes the road uncertain","forces a pause under shelter","uncovers a long-forgotten marker"}},
["Encounter"]={{"A merchant with an overturned cart","Two rivals disputing a map","A lost child with a guardian nearby","A suspicious watch patrol","A hungry animal guarding its young","An eccentric pilgrim","A stranger offering directions"},{"wants help, not payment","has misunderstood the situation","offers an unlikely bargain","knows a safer route","needs a witness"}},
["Reward"]={{"A repaired compass","A handwritten map","A carved wooden token","A tiny silver bell","A bundle of herbs","A letter of introduction","A meal and a dry bed"},{"comes with a strange story","was meant for someone else","is offered in genuine thanks","holds a clue to a future adventure"}},
["Twist"]={{"The witness was mistaken.","The object was planted.","The feared monster is a decoy.","The rival is secretly helping.","The map is upside down.","The debt was already paid.","The locked door hides a mundane surprise."},{"Offer the group a new choice.","Let a previous decision matter.","Reveal it through a conversation, not a forced roll."}},
["Tavern"]={{"A bard rehearses one dreadful rhyme.","A cook insists everyone try a questionable stew.","A patron challenges the furniture to a duel.","A quiet traveler leaves an extra mug untouched.","Two friends argue about the best fishing spot.","A mouse has allegedly stolen the inn's key."},{"A curious visitor might learn something.","The conversation could lead to a small favor.","Someone offers a ridiculous reward."}},
["Rumor"]={{"A lantern glows in an empty tower","A bridge hums at midnight","A wagon returns with no driver","A lost compass points toward a bakery","A fisherman catches a sealed letter","A statue wears a different hat each morning"},{"but nobody agrees who first saw it.","and a local eccentric claims to know why.","though the explanation may be perfectly ordinary.","and a traveler offers to investigate."}}
}
ST.generatorKinds={"NPC","Weather","Encounter","Reward","Twist","Tavern","Rumor"}
function ST.generate(kind,rng)
    local rows=tables[kind]; if not rows then return nil,"Choose a generator." end
    rng=rng or math.random
    local out={} for _,row in ipairs(rows) do out[#out+1]=row[rng(1,#row)] end
    if kind=="NPC" then return out[1].." "..out[2]..", "..out[3].." who "..out[4].."." end
    return table.concat(out," ")
end
