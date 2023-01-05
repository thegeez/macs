var popup_search_str = "";
var popup_search_debounce_timer = null;
var popup_search_highlight_index = 0;

var popup_empty_sugestions_string = "No suggestions available";
var popup_help_sugestions_string = "Type to find usernames"

function mentionIndexSuggestions() {
    var popup = document.getElementById("mention_popup");
    if (!popup) { return; }

    var highlight_idx = popup_search_highlight_index;
    if (highlight_idx > popup.childNodes.length - 2) { // also skip close
        highlight_idx = popup.childNodes.length - 2;
        popup_search_highlight_index = highlight_idx;
    } else {
        if (highlight_idx < 0) {
            highlight_idx = 0;
            popup_search_highlight_index = 0;
        }
    }
    highlight_idx = highlight_idx + 1; // skip close button
    for (var i = 1; i < popup.childNodes.length; i++) {
        var childNode = popup.childNodes[i];
        if (childNode && childNode.setAttribute) {
            if (highlight_idx == i) {
                childNode.setAttribute("class","highlight");
            } else {
                childNode.setAttribute("class","");
            }
        }
    }
}

function mentionReplaceSuggestions(suggestions) {
    var popup = document.getElementById("mention_popup");
    if (!popup) { return; }
    var suggestions_by_username = {};

    // keep close button at 0
    for (var i = popup.childNodes.length; i > 0; i--) {
        var childNode = popup.childNodes[i];
        if (childNode) {
            //popup.removeChild(childNode);
            childNode.remove();
        }
    }
    if (suggestions && suggestions.length > 0){
        for (idx in suggestions) {
            var suggestion = suggestions[idx];
            var username = suggestion.username;
            var entry = document.createElement("div");
            entry.setAttribute("data-username", username);
            entry.appendChild(document.createTextNode(username));
            popup.appendChild(entry);
        }
        mentionIndexSuggestions();
    } else {
        if (popup_search_str && popup_search_str.length > 1) {
            popup.appendChild(document.createTextNode(popup_empty_sugestions_string));
        } else {
            popup.appendChild(document.createTextNode(popup_help_sugestions_string));
        }
    }
}

function mentionAutoComplete() {
    if (popup_search_debounce_timer) {
        window.clearTimeout(popup_search_debounce_timer);
        popup_search_debounce_timer = null;
    }

    var link = "/mention_autocomplete?str=" + popup_search_str;
    var xhttp = new XMLHttpRequest();
    xhttp.onreadystatechange = function() {
        if (this.readyState == 4 && this.status == 200) {
            var suggestions = JSON.parse(xhttp.responseText);
            mentionReplaceSuggestions(suggestions);
        }
    };
    xhttp.open("GET", link, true);
    xhttp.send();



    
    // window.setTimeout(function() {
    //     var suggestions = [{username: "userone"}, {username: "leafo"}, {username: "fart42"}];
    //     mentionReplaceSuggestions(suggestions);
    // },
    //                   700);
}

function closeMentionPopup(textarea_el) {
    var popup = document.getElementById("mention_popup");
    if (popup) {
        textarea_el.parentNode.removeChild(popup);
        textarea_el.focus();
        popup_search_str = "";
        popup_search_highlight_index = 0;
        if (popup_search_debounce_timer) {
            window.clearTimeout(popup_search_debounce_timer);
            popup_search_debounce_timer = null;
        }
    }
}

// e.which == 64 == @
// e.which == 27 == ESC
// e.which == 32 == space
// e.which == 13 == enter
var kc_at = 64;
var kc_esc = 27;
var kc_space = 32;
var kc_enter = 13;
var kc_up = 38;
var kc_down = 40;
var kc_left = 37;
var kc_right = 39;
var kc_backspace = 8;

function mentionKeyUp(textarea_el, e) {
    if (e.which == kc_esc) { // esc only fires keyup, not keypress
        var popup = document.getElementById("mention_popup");
        if (popup) {
            closeMentionPopup(textarea_el);
        }
        return;
    }
    if (e.which == kc_backspace) {
        var popup = document.getElementById("mention_popup");
        if (popup) {
            if (popup_search_str.length == 0) {
                closeMentionPopup(textarea_el);
                return;
            }
            popup_search_str = popup_search_str.substring(0, popup_search_str.length - 1);
            if (!popup_search_debounce_timer) {
                popup_search_debounce_timer = window.setTimeout(mentionAutoComplete, 200);
            }
        }
        return;
    }
}
function mentionKeyDown(textarea_el, e) {
    if (e.which == kc_up ||
        e.which == kc_left) {
        var popup = document.getElementById("mention_popup");
        if (popup) {
            popup_search_highlight_index--;
            mentionIndexSuggestions();
            e.preventDefault();
            e.stopPropagation();
            return false;
        }
    }
    if (e.which == kc_down ||
        e.which == kc_right) {
        var popup = document.getElementById("mention_popup");
        if (popup) {
            popup_search_highlight_index++;
            
            e.preventDefault();
            e.stopPropagation();
            mentionIndexSuggestions();
            return false;
        }
    }

}

function mentionKeyPress(textarea_el, e) {
    
    if (// e.which == kc_esc || // handled in mentionKeyUp
        e.which == kc_space) {
        closeMentionPopup(textarea_el);
        
        return;
    }
    if (e.which == kc_enter) {
        var popup = document.getElementById("mention_popup");
        if (popup) {
            try {
                var cn = popup.childNodes[popup_search_highlight_index + 1];
                if (!cn) { return; }
                var to_insert = cn.getAttribute("data-username");
                if (to_insert == popup_empty_sugestions_string ||
                    to_insert == popup_help_sugestions_string) { return; }
                to_insert = to_insert.substring(popup_search_str.length || 0); // chop of already typed part
                textarea_el.setRangeText(to_insert, textarea_el.selectionStart, textarea_el.selectionEnd, "end");
                closeMentionPopup(textarea_el);
                e.preventDefault(); // do not insert enter chr too
                e.stopPropagation();
            } catch (e) {
                //console.log("ex",e);
            }
        }
        return true;
    }
    if (e.which == kc_at) {
        var popup = document.getElementById("mention_popup");
        if (!popup) {
            popup = document.createElement("div");
            popup.setAttribute("id", "mention_popup");
            popup.setAttribute("class", "mention_popup");
            var close_btn = document.createElement("div");
            close_btn.setAttribute("class","close_btn");
            close_btn.addEventListener("click", function() { closeMentionPopup(textarea_el); },{once: true});
            close_btn.appendChild(document.createTextNode("close"));
            popup.appendChild(close_btn);
            if (popup_search_str && popup_search_str.length > 1) {
                popup.appendChild(document.createTextNode(popup_empty_sugestions_string));
            } else  {
                popup.appendChild(document.createTextNode(popup_help_sugestions_string));
            }
            
            textarea_el.insertAdjacentElement("afterend",popup);
        }
        return;
    }
    var popup = document.getElementById("mention_popup");
    if (popup) {
        popup_search_str = popup_search_str + e.key;
        if (!popup_search_debounce_timer) {
            popup_search_debounce_timer = window.setTimeout(mentionAutoComplete, 200);
        }
    }
    
}

function enhanceTextarea(el) {
    if (!el.getAttribute("wa-enhanced")) {
            el.setAttribute("wa-enhanced", true);
            el.onkeydown = function(e) {
                return mentionKeyDown(el, e);
            }
            el.onkeyup = function(e) {
                return mentionKeyUp(el, e);
            };
            el.onkeypress = function(e) {
                return mentionKeyPress(el, e);
            };
        };
}

function runEnhance(){
    var txas = document.querySelectorAll("textarea[wa-mention]");

    txas.forEach(function(el) {
        enhanceTextarea(el);
        console.log("ENHANVE!!!", el);
    });


}



function inline_reply() {
    var us_el = event.srcElement;
    var parent_post_id = us_el.getAttribute("data-parent-post-id");

    var uniq_inline_reply_id = "reply_inline_" + parent_post_id;
    var orig = us_el.cloneNode(true);

    var form_el = document.getElementsByClassName("reply_form")[0];

    var form_action = form_el.getAttribute("action");

    // find ?page=2 query param
    var page_href = window.location.href;
    var page_regex = new RegExp('[?&]page(=([^&#]*)|&|#|$)');
    var page_results = page_regex.exec(page_href);
    var page_part_str = "";
    if (page_results && page_results[2]) {
        page_part_str = "&page=" + page_results[2];
    }

    var form_action_parts = form_action.split("/");

    // 0 empty 1 forum 2 topics 3 topic_id
    var form_action = form_action_parts[0] + "/" + form_action_parts[1] +"/"+ form_action_parts[2] +"/"+ form_action_parts[3] + "/new-reply?parent_id=" + parent_post_id + page_part_str;

    form_el.setAttribute("action", form_action);

    var root_el = us_el.parentNode;
    var form_clone_el = form_el.cloneNode(true);
    var new_text_area = form_clone_el.getElementsByTagName("textarea")[0];
    new_text_area.value = "";
    new_text_area.setAttribute("placeholder","Type to reply ..");

    var cancel_fn = function(ev){
        var inline_form_el = root_el.getElementsByClassName(uniq_inline_reply_id)[0];
        root_el.replaceChild(us_el,inline_form_el);
        ev.preventDefault();
    }

    var cn_el = document.createElement('a');
    cn_el.setAttribute("href", "#");
    cn_el.addEventListener("click", cancel_fn, {once: true});
    var ab_el = document.createElement('b');
    ab_el.appendChild(document.createTextNode("Cancel"));
    cn_el.appendChild(ab_el);

    var inline_form_el = document.createElement("div");
    inline_form_el.setAttribute("class",uniq_inline_reply_id);
    inline_form_el.appendChild(form_clone_el);
    var submit_el = inline_form_el.getElementsByTagName("button")[0];
    submit_el.parentNode.appendChild(cn_el);

    root_el.replaceChild(inline_form_el, us_el);
}
