# frozen_string_literal: true
require 'spec_helper'

describe GS::Command do
  subject(:command) { described_class.new }

  describe '#initialize' do
    context 'when no arguments are present' do
      it 'uses the global configuration object' do
        expect(command.configuration).to be(GS.configuration)
      end

      it 'uses the globally configured logger object' do
        expect(command.logger).to be(GS.configuration.logger)
      end

      it 'uses the globally configured default options' do
        expect(command.options).to eql(GS.configuration.default_options)
      end
    end
  end

  describe '#option' do
    context 'when a value is present' do
      let(:value) { 'DeviceCMYK' }

      before { command.option(GS::PROCESS_COLOR_MODEL, value) }

      it 'sets the option with the value' do
        expect(command.options).to include(GS::PROCESS_COLOR_MODEL => value)
      end
    end

    context 'when no value is present' do
      before { command.option(GS::NO_PAUSE) }

      it 'sets the option with no value' do
        expect(command.options).to include(GS::NO_PAUSE => nil)
      end
    end
  end

  describe '#run' do
    subject(:command) { described_class.new(logger: logger) }

    let(:stream) { double(read: output) }
    let(:output) { 'mock-output' }
    let(:thread) { double(value: status) }
    let(:status) { double }
    let(:logger) { double(info: nil) }
    let(:inputs) { 'input.ps' }

    before { allow(Open3).to receive(:popen2e).and_yield(nil, stream, thread) }

    it 'builds and executes the command correctly' do
      expect(Open3).to receive(:popen2e).with(
        command.configuration.bin_path,
        "-d#{GS::BATCH}",
        "-d#{GS::SAFER}",
        inputs
      )

      command.run(inputs)
    end

    it 'does not log Ghostscript output' do
      expect(logger).not_to receive(:info)

      command.run(inputs)
    end

    it 'returns the resulting process status' do
      expect(command.run(inputs)).to be(status)
    end

    it 'passes array inputs as argv elements without shell parsing' do
      inputs = ['input path.ps', 'input.ps; touch /tmp/pwn']

      expect(Open3).to receive(:popen2e).with(
        command.configuration.bin_path,
        "-d#{GS::BATCH}",
        "-d#{GS::SAFER}",
        'input path.ps',
        'input.ps; touch /tmp/pwn'
      )

      command.run(inputs)
    end

    it 'parses shell-compatible input strings without invoking a shell' do
      inputs = "'input path.ps' second.ps"

      expect(Open3).to receive(:popen2e).with(
        command.configuration.bin_path,
        "-d#{GS::BATCH}",
        "-d#{GS::SAFER}",
        'input path.ps',
        'second.ps'
      )

      command.run(inputs)
    end

    it 'keeps option values as single argv elements' do
      command.option(GS::OUTPUT_FILE, 'out.ps; touch /tmp/pwn')

      expect(Open3).to receive(:popen2e).with(
        command.configuration.bin_path,
        "-d#{GS::BATCH}",
        "-d#{GS::SAFER}",
        "-s#{GS::OUTPUT_FILE}=out.ps; touch /tmp/pwn",
        inputs
      )

      command.run(inputs)
    end

    it 'rejects input arguments that Ghostscript would parse as switches' do
      expect do
        command.run('-dNOSAFER input.ps')
      end.to raise_error(ArgumentError, /input arguments must not start/)
    end

    it 'rejects invalid option names' do
      expect do
        command.option("#{GS::OUTPUT_FILE}; touch /tmp/pwn", 'out.ps')
      end.to raise_error(ArgumentError, /invalid Ghostscript option name/)
    end

    it 'rejects unsafe Ghostscript options by default' do
      expect do
        described_class.new(options: { GS::NO_SAFER => nil })
      end.to raise_error(ArgumentError, /NOSAFER is disabled/)
    end

    it 'rejects OutputFile pipe targets by default' do
      expect do
        command.option(GS::OUTPUT_FILE, '|sh')
      end.to raise_error(ArgumentError, /pipe targets are disabled/)
    end

    it 'allows unsafe Ghostscript options when explicitly configured' do
      configuration = GS::Configuration.new
      configuration.allow_unsafe_options = true

      command = described_class.new(
        configuration: configuration,
        options: { GS::NO_SAFER => nil },
        logger: logger
      )

      expect(command.options).to include(GS::NO_SAFER => nil)
      expect(command.options).not_to include(GS::SAFER)
    end

    it 'allows OutputFile pipe targets when explicitly configured' do
      configuration = GS::Configuration.new
      configuration.allow_unsafe_options = true

      command = described_class.new(
        configuration: configuration,
        options: { GS::OUTPUT_FILE => '%pipe%cat' },
        logger: logger
      )

      expect(command.options).to include(GS::OUTPUT_FILE => '%pipe%cat')
    end
  end
end
