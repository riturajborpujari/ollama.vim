vim9script

var buf = 0
var DEFAULT_OLLAMA_HOST_PORT = '127.0.0.1:11434'
var DEFAULT_OLLAMA_MODEL_NAME = 'qwen2.5-coder:7b'

def OnStdout(chan: channel, msg: string)
    for line in split(msg, "\n")
        if line == ''
            continue
        endif

        var data = json_decode(line)
        if has_key(data, 'response') == 0
			continue
		endif
		var lines = split(data.response, "\n", 1)
		lines[0] = getbufline(buf, '$')[0] .. lines[0]
		setbufline(buf, '$', lines[0])

		if len(lines) > 1
			appendbufline(buf, '$', lines[1 : ])
		endif
    endfor
enddef

def GetOllamaHostPort(): string
	var from_env = getenv("OLLAMA_HOST_PORT")
	if from_env != v:null
		return from_env
	endif

	return DEFAULT_OLLAMA_HOST_PORT
enddef

def GetOllamaModelName(): string
	var from_env = getenv("OLLAMA_MODEL_NAME")
	if from_env != v:null
		return from_env
	endif

	return DEFAULT_OLLAMA_MODEL_NAME
enddef

def OllamaImplement()
	var OLLAMA_HOST_PORT = GetOllamaHostPort()
	var context = getline("'<", "'>")
	var src_filetype = &filetype

	var prompt = [
		"You are a coding assistant",
		"Below is the partial code written in " .. src_filetype .. " language -"
	] +
	context +
	[
		"",
		"Implement code as described in the 'TODO' comment section",
		"No explanations. Just output the code"
	]
	
	var payload = json_encode({
		'model': OLLAMA_MODEL,
		'prompt': join(prompt, '\n'),
		'stream': v:true,
		'options': {
			'temperature': 0.1,
		},
	})

	var command = [
		'curl',
		'--silent',
		'-X', 'POST',
		'http://' .. OLLAMA_HOST_PORT .. '/api/generate',
		'-d', payload
	]

	buf = bufadd("Ollama.vim")
	setbufvar(bufname(buf), "&buftype", "nofile")
	setbufvar(bufname(buf), "&swapfile", 0)
	setbufvar(bufname(buf), "&filetype", src_filetype)
	setbufvar(bufname(buf), "&textwidth", 80)
	bufload(bufnr(buf))
	execute 'vsplit ' .. bufname(buf)

	setbufline(buf, 1, [
		"Ollama.vim",
		"Prompt: "
	] + 
	prompt + 
	[
		"Response:",
		""
	])

	var jobidentifier = job_start(command, { "out_cb": OnStdout, "err_io": "null" })
enddef

command! -nargs=0 -range OllamaImplement call OllamaImplement()

# Example Mappings
#vnoremap <leader>ai :OllamaImplement<cr>
