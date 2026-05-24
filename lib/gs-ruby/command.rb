# frozen_string_literal: true
require 'open3'
require 'shellwords'
require 'gs-ruby/options'

module GS
  # Command object for running a command with various options.
  #
  # * This is usually not instantiated directly, but rather by way of
  #   calling +GS.run+.
  class Command
    attr_reader :configuration,
                :options

    attr_accessor :logger

    VALID_OPTION_NAME = /\A[A-Za-z][A-Za-z0-9]*\z/.freeze

    # Initializes a new command instance.
    #
    # * If no configuration object is passed or is +nil+, the value of
    #   +GS.configuration+ is used as the configuration object
    #
    # * Any options passed are merged with +GS.configuration.default_options+
    #   so that any option can be deleted if necessary
    #
    # * If no logger object is passed or is +nil+, the value of
    #   +GS.configuration.logger+ is used as the logger object
    #
    # @param [Configuration] configuration the configuration object
    # @param [Hash] options the key-value pairs of command options
    # @param [Logger] logger the logger object
    def initialize(configuration: nil, options: {}, logger: nil)
      @configuration = configuration || GS.configuration
      @options = @configuration.default_options.merge(options)
      @logger = logger || @configuration.logger
      apply_safety_policy
      validate_options!
    end

    # Sets a command option with an optional value.
    #
    # * If a value is passed, the resulting switch will be in the form
    #   +-sName=Value+. If no value is passed, the resulting switch will be
    #   in the form +-dName+.
    #
    # @param name [String] the name of the option
    # @param value [Object] the value of the option
    def option(name, value = nil)
      validate_option!(name)
      validate_unsafe_option!(name)
      validate_option_value!(name, value)
      options[name] = value
      apply_safety_policy
    end

    # Executes the command with the specified input.
    #
    # @param [String, Array<String>] inputs the input arguments to the command
    #
    # @return [Process::Status] describing the result of running the command
    def run(inputs)
      argv = build_argv(inputs)

      status = nil
      Open3.popen2e(*argv) do |_, stdout_and_stderr, wait_thr|
        stdout_and_stderr.read
        status = wait_thr.value
      end

      status
    end

    private

    def build_argv(inputs)
      [configuration.bin_path, *build_switches, *normalize_inputs(inputs)]
    end

    def build_switches
      options
        .map { |(n, v)| v.nil? ? "-d#{n}" : "-s#{n}=#{v}" }
    end

    def normalize_inputs(inputs)
      normalized_inputs =
        if inputs.nil?
          []
        elsif inputs.respond_to?(:to_ary)
          inputs.flatten.map(&:to_s)
        else
          Shellwords.split(inputs.to_s)
        end

      validate_inputs!(normalized_inputs)
      normalized_inputs
    end

    def apply_safety_policy
      if option_enabled?(GS::NO_SAFER)
        validate_unsafe_option!(GS::NO_SAFER)
        delete_option(GS::SAFER)
      else
        options[GS::SAFER] = nil
      end
    end

    def validate_options!
      options.each_key do |name|
        validate_option!(name)
        validate_unsafe_option!(name)
      end
      options.each { |name, value| validate_option_value!(name, value) }
    end

    def validate_option!(name)
      return if VALID_OPTION_NAME.match?(name.to_s)

      raise ArgumentError, "invalid Ghostscript option name: #{name.inspect}"
    end

    def validate_unsafe_option!(name)
      return unless name.to_s == GS::NO_SAFER
      return if configuration.allow_unsafe_options?

      raise ArgumentError, "#{GS::NO_SAFER} is disabled by default"
    end

    def validate_option_value!(name, value)
      return unless unsafe_output_file?(name, value)
      return if configuration.allow_unsafe_options?

      raise ArgumentError, "#{GS::OUTPUT_FILE} pipe targets are disabled by default"
    end

    def validate_inputs!(inputs)
      unsafe_input = inputs.find { |input| input.start_with?('-') }
      return unless unsafe_input

      raise ArgumentError, "input arguments must not start with '-': #{unsafe_input.inspect}"
    end

    def unsafe_output_file?(name, value)
      return false unless name.to_s == GS::OUTPUT_FILE
      return false if value.nil?

      value = value.to_s
      value.start_with?('|') || value.downcase.start_with?('%pipe%')
    end

    def option_enabled?(name)
      options.any? { |option_name, _| option_name.to_s == name.to_s }
    end

    def delete_option(name)
      options.delete_if { |option_name, _| option_name.to_s == name.to_s }
    end
  end
end
